#!/bin/bash
# Listen with songrec and print the first recognized song as one-line JSON.
# Works whether songrec prints JSON compact or pretty (multi-line).
# Exit: 0 = done (stdout empty if nothing found), 1 = songrec/audio device missing

INTERVAL=2
TOTAL_DURATION=30
SOURCE_TYPE="monitor"  # monitor | input

while getopts "i:t:s:" opt; do
  case $opt in
    i) INTERVAL=$OPTARG ;;
    t) TOTAL_DURATION=$OPTARG ;;
    s) SOURCE_TYPE=$OPTARG ;;
    *) exit 1 ;;
  esac
done

command -v songrec >/dev/null 2>&1 || exit 1

if [ "$SOURCE_TYPE" = "monitor" ]; then
    AUDIO_DEVICE="$(pactl get-default-sink).monitor"
elif [ "$SOURCE_TYPE" = "input" ]; then
    AUDIO_DEVICE="$(pactl get-default-source)"
else
    exit 1
fi

if [ -z "$AUDIO_DEVICE" ] || ! pactl list short sources | cut -f2 | grep -qxF "$AUDIO_DEVICE"; then
    exit 1
fi

timeout "$TOTAL_DURATION" songrec listen --audio-device "$AUDIO_DEVICE" \
    --request-interval "$INTERVAL" --json --disable-mpris 2>/dev/null |
python3 -I -c '
import json, sys
dec = json.JSONDecoder()
buf = ""
for line in sys.stdin:
    buf += line
    while True:
        s = buf.lstrip()
        start = s.find("{")
        if start < 0:
            buf = ""
            break
        try:
            obj, end = dec.raw_decode(s[start:])
        except json.JSONDecodeError:
            buf = s[start:]  # incomplete object, wait for more lines
            break
        buf = s[start + end:]
        if isinstance(obj, dict) and obj.get("matches") and obj.get("track"):
            print(json.dumps(obj, ensure_ascii=False), flush=True)
            sys.exit(0)
'
exit 0
