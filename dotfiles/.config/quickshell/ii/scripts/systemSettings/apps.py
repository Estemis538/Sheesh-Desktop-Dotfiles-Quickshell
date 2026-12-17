#!/usr/bin/env python3
"""List visible desktop applications with where they come from, as JSON.
[{id, name, comment, icon, path, source: pacman|flatpak|local, pkg, size}]"""
import configparser, glob, json, os, subprocess

home = os.path.expanduser("~")
dirs = [  # earlier dirs win
    f"{home}/.local/share/applications",
    f"{home}/.local/share/flatpak/exports/share/applications",
    "/var/lib/flatpak/exports/share/applications",
    "/usr/local/share/applications",
    "/usr/share/applications",
]
lang = (os.environ.get("LANG") or "en").split(".")[0]
short = lang.split("_")[0]
apps, seen = [], set()
for d in dirs:
    for path in sorted(glob.glob(d + "/*.desktop")):
        did = os.path.basename(path)
        if did in seen:
            continue
        seen.add(did)
        cp = configparser.RawConfigParser(strict=False, interpolation=None)
        cp.optionxform = str
        try:
            cp.read(path, encoding="utf-8")
            e = cp["Desktop Entry"]
        except Exception:
            continue
        if e.get("Type") != "Application" or e.get("NoDisplay", "").lower() == "true" or e.get("Hidden", "").lower() == "true":
            continue
        name = e.get(f"Name[{lang}]") or e.get(f"Name[{short}]") or e.get("Name") or did
        comment = e.get(f"Comment[{lang}]") or e.get(f"Comment[{short}]") or e.get("Comment") or ""
        real = os.path.realpath(path)
        if "/flatpak/" in real:
            src, pkg = "flatpak", did[:-8]
        elif real.startswith(home):
            src, pkg = "local", ""
        else:
            src, pkg = "pacman", ""
        apps.append({"id": did[:-8], "name": name, "comment": comment, "icon": e.get("Icon", ""), "path": real, "source": src, "pkg": pkg, "size": 0})

# owning pacman packages, in one call
pac = [a for a in apps if a["source"] == "pacman"]
if pac:
    out = subprocess.run(["pacman", "-Qqo"] + [a["path"] for a in pac], capture_output=True, text=True).stdout.split("\n")
    # -Qqo prints one name per owned file, in order; unowned files print nothing, so map per file instead when counts differ
    if len([o for o in out if o]) == len(pac):
        for a, o in zip(pac, out):
            a["pkg"] = o
    else:
        for a in pac:
            r = subprocess.run(["pacman", "-Qqo", a["path"]], capture_output=True, text=True)
            a["pkg"] = r.stdout.strip()
            if not a["pkg"]:
                a["source"] = "local"
    sizes = {}
    for l in subprocess.run(["expac", "-Q", "%n\t%m"], capture_output=True, text=True).stdout.split("\n"):
        if "\t" in l:
            n, m = l.split("\t")
            sizes[n] = int(m)
    for a in pac:
        a["size"] = sizes.get(a["pkg"], 0)
fl = {}
for l in subprocess.run(["flatpak", "list", "--app", "--columns=application,size"], capture_output=True, text=True).stdout.split("\n"):
    if "\t" in l:
        n, s = l.split("\t")
        fl[n] = s
for a in apps:
    if a["source"] == "flatpak":
        a["sizeText"] = fl.get(a["pkg"], "")
apps.sort(key=lambda a: a["name"].lower())
print(json.dumps(apps, ensure_ascii=False))
