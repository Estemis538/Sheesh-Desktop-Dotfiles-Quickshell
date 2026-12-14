#!/usr/bin/env bash
# Download a track's cover to <out>.
# 1) the player's own art URL (http/https or file://)
# 2) if the player gives none (e.g. SoundCloud Desktop for some tracks), look the
#    song up on the iTunes Search API by artist + title, then by title alone.
# Usage: fetch-cover.sh <out> <artUrl> <artist> <title>
# Exit 0 = <out> is a non-empty image.
out="$1"; url="$2"; artist="$3"; title="$4"
mkdir -p "$(dirname "$out")"
[ -s "$out" ] && exit 0
# keep the cache small
find "$(dirname "$out")" -type f -mtime +7 -delete 2>/dev/null

if [ -n "$url" ]; then
    case "$url" in
        file://*) cp -f "${url#file://}" "$out" 2>/dev/null ;;
        *) curl -4 -sSL -m 15 "$url" -o "$out" ;;
    esac
    [ -s "$out" ] && exit 0
fi

[ -n "$title" ] || exit 1
# Drop noise that hurts matching: (feat ...), [..], "prod.", "slowed", emojis/punctuation runs
clean=$(printf '%s' "$title" | sed -E 's/\([^)]*\)|\[[^]]*\]//g; s/(prod\.?|slowed|reverb|sped up|official (music )?video|lyrics?)//Ig; s/[|•]+/ /g; s/ +/ /g; s/^ +| +$//g')
short=$(printf '%s' "$clean" | awk '{for(i=1;i<=NF&&i<=5;i++) printf "%s ", $i}')

lookup() {
    curl -s -m 10 -G 'https://itunes.apple.com/search' --data-urlencode "term=$1" \
        -d entity=song -d limit=1 | jq -r '.results[0].artworkUrl100 // empty' 2>/dev/null
}
for term in "$artist $clean" "$clean" "$short"; do
    [ -n "${term// /}" ] || continue
    art=$(lookup "$term")
    if [ -n "$art" ]; then
        curl -4 -sSL -m 15 "${art/100x100bb/600x600bb}" -o "$out"
        [ -s "$out" ] && exit 0
    fi
done
rm -f "$out"
exit 1
