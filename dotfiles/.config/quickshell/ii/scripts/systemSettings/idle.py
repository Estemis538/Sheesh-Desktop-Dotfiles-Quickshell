#!/usr/bin/env python3
"""Read / change hypridle listener timeouts.
usage: idle.py get                -> JSON {"lock": s, "dpms": s, "suspend": s}  (0 = disabled)
       idle.py set KIND SECONDS   -> KIND: lock | dpms | suspend; 0 disables the listener
Listeners are recognised by their on-timeout command. Disabled blocks are kept as '#ss ' comments."""
import json, os, re, shutil, sys

PATH = os.path.expanduser("~/.config/hypr/hypridle.conf")
KINDS = {"lock": r"lock-session|lock_cmd|hyprlock", "dpms": r"dpms", "suspend": r"suspend"}

def blocks(lines):
    """yield (start, end, disabled, text) of every listener block"""
    i = 0
    while i < len(lines):
        raw = lines[i]
        dis = raw.startswith("#ss ")
        s = raw[4:] if dis else raw
        if re.match(r"\s*listener\s*\{", s):
            j = i
            while j < len(lines) and "}" not in (lines[j][4:] if dis and lines[j].startswith("#ss ") else lines[j]):
                j += 1
            yield i, j, dis, "".join(l[4:] if dis and l.startswith("#ss ") else l for l in lines[i:j + 1])
            i = j + 1
        else:
            i += 1

def kind_of(text):
    m = re.search(r"on-timeout\s*=\s*(.*)", text)
    cmd = m.group(1) if m else ""
    for k in ("dpms", "suspend", "lock"):
        if re.search(KINDS[k], cmd):
            return k
    return None

lines = open(PATH, encoding="utf-8").readlines()
if sys.argv[1] == "get":
    out = {"lock": 0, "dpms": 0, "suspend": 0}
    for a, b, dis, text in blocks(lines):
        k = kind_of(text)
        if k and not dis:
            m = re.search(r"timeout\s*=\s*(\d+)", text)
            out[k] = int(m.group(1)) if m else 0
    print(json.dumps(out))
else:
    kind, secs = sys.argv[2], int(sys.argv[3])
    shutil.copy(PATH, PATH + ".bak-settings")
    for a, b, dis, text in blocks(lines):
        if kind_of(text) != kind:
            continue
        for i in range(a, b + 1):
            l = lines[i][4:] if lines[i].startswith("#ss ") else lines[i]
            if secs > 0 and re.match(r"\s*timeout\s*=", l):
                l = re.sub(r"(timeout\s*=\s*)\d+(.*)", lambda m: m.group(1) + str(secs), l).rstrip("\n") + "\n"
            lines[i] = l if secs > 0 else "#ss " + l
        break
    open(PATH, "w", encoding="utf-8").writelines(lines)
