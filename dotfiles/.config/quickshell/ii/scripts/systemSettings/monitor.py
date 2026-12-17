#!/usr/bin/env python3
"""Edit the hl.monitor({...}) block of one output in the Hyprland Lua config.
usage: monitor.py FILE OUTPUT key=value [key=value ...]   (keys: mode, scale, transform, position)
Numbers are written bare, everything else quoted. A backup FILE.bak-settings is kept."""
import re, sys, shutil

path, output, *pairs = sys.argv[1:]
src = open(path, encoding="utf-8").read()
blocks = list(re.finditer(r"hl\.monitor\(\{(.*?)\}\)", src, re.S))
target = None
for b in blocks:
    if re.search(r'output\s*=\s*"%s"' % re.escape(output), b.group(1)):
        target = b
        break

def fmt(v):
    try:
        float(v)
        return v
    except ValueError:
        return '"%s"' % v

if target is None:
    body = '\n    output = "%s",' % output
    for kv in pairs:
        k, v = kv.split("=", 1)
        body += "\n    %s = %s," % (k, fmt(v))
    new_src = src.rstrip() + "\n\nhl.monitor({%s\n})\n" % body.rstrip(",")
else:
    body = target.group(1)
    for kv in pairs:
        k, v = kv.split("=", 1)
        line = "%s = %s" % (k, fmt(v))
        if re.search(r"\b%s\s*=" % k, body):
            body = re.sub(r"\b%s\s*=\s*(\"[^\"]*\"|[^,\n]+)" % k, line, body, count=1)
        else:
            body = body.rstrip().rstrip(",") + ",\n    " + line + "\n"
    new_src = src[:target.start(1)] + body + src[target.end(1):]

shutil.copyfile(path, path + ".bak-settings")
open(path, "w", encoding="utf-8").write(new_src)
