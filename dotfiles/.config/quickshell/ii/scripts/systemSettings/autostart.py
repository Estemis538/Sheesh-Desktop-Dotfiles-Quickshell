#!/usr/bin/env python3
"""Apps started at login, kept in ~/.config/hypr/custom/autostart.lua (required from custom/execs.lua).
usage: autostart.py list | add DESKTOP_ID | remove DESKTOP_ID | enable DESKTOP_ID | disable DESKTOP_ID"""
import configparser, glob, json, os, re, sys

home = os.path.expanduser("~")
LUA = f"{home}/.config/hypr/custom/autostart.lua"
EXECS = f"{home}/.config/hypr/custom/execs.lua"
DIRS = [f"{home}/.local/share/applications", f"{home}/.local/share/flatpak/exports/share/applications",
        "/var/lib/flatpak/exports/share/applications", "/usr/local/share/applications", "/usr/share/applications"]
LINE = re.compile(r'^\s*(--\s*)?hl\.exec_cmd\((".*")\)\s*--\s*@app\s+(\S+)')

def entry(did):
    for d in DIRS:
        p = f"{d}/{did}.desktop"
        if os.path.exists(p):
            cp = configparser.RawConfigParser(strict=False, interpolation=None)
            cp.optionxform = str
            cp.read(p, encoding="utf-8")
            return cp["Desktop Entry"]
    return None

def read():
    items = []
    if os.path.exists(LUA):
        for l in open(LUA, encoding="utf-8"):
            m = LINE.match(l)
            if m:
                items.append({"id": m.group(3), "cmd": json.loads(m.group(2)), "enabled": not m.group(1)})
    return items

def write(items):
    os.makedirs(os.path.dirname(LUA), exist_ok=True)
    with open(LUA, "w", encoding="utf-8") as f:
        f.write("-- Managed by «Параметры» → Приложения → Автозагрузка. Edits here may be overwritten.\n")
        f.write('hl.on("hyprland.start", function ()\n')
        for it in items:
            f.write(f'    {"" if it["enabled"] else "-- "}hl.exec_cmd({json.dumps(it["cmd"], ensure_ascii=False)}) -- @app {it["id"]}\n')
        f.write("end)\n")
    # make sure custom/execs.lua loads it
    src = open(EXECS, encoding="utf-8").read() if os.path.exists(EXECS) else ""
    if 'require("custom.autostart")' not in src:
        with open(EXECS, "a", encoding="utf-8") as f:
            f.write(('\n' if src and not src.endswith('\n') else '') + 'require("custom.autostart") -- apps from «Параметры» → Автозагрузка\n')

cmd = sys.argv[1]
items = read()
if cmd == "list":
    out = []
    for it in items:
        e = entry(it["id"])
        out.append(dict(it, name=(e.get("Name[ru]") or e.get("Name")) if e else it["id"], icon=e.get("Icon", "") if e else ""))
    print(json.dumps(out, ensure_ascii=False))
    sys.exit(0)
did = sys.argv[2]
if cmd == "add" and not any(i["id"] == did for i in items):
    e = entry(did)
    if e is None:
        sys.exit("no such app")
    exe = re.sub(r"\s*%[a-zA-Z]", "", e.get("Exec", "")).strip()
    items.append({"id": did, "cmd": exe, "enabled": True})
elif cmd == "remove":
    items = [i for i in items if i["id"] != did]
elif cmd in ("enable", "disable"):
    for i in items:
        if i["id"] == did:
            i["enabled"] = cmd == "enable"
write(items)
