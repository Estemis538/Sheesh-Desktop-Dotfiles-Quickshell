#!/usr/bin/env python3
"""Default applications per kind, as JSON: {kind: {current, apps:[{id,name,icon}]}}.
usage: defaults.py            -> list
       defaults.py set KIND ID.desktop"""
import configparser, glob, json, os, subprocess, sys

KINDS = {
    "browser": ["x-scheme-handler/http", "x-scheme-handler/https", "text/html", "application/xhtml+xml"],
    "files": ["inode/directory"],
    "mail": ["x-scheme-handler/mailto"],
    "image": ["image/png", "image/jpeg", "image/webp", "image/gif", "image/bmp", "image/svg+xml"],
    "video": ["video/mp4", "video/x-matroska", "video/webm", "video/quicktime", "video/x-msvideo"],
    "music": ["audio/mpeg", "audio/flac", "audio/ogg", "audio/x-wav", "audio/mp4"],
    "pdf": ["application/pdf"],
    "text": ["text/plain", "text/markdown", "application/x-shellscript"],
    "archive": ["application/zip", "application/x-7z-compressed", "application/x-tar", "application/x-rar", "application/gzip"],
}
if len(sys.argv) > 1 and sys.argv[1] == "set":
    kind, did = sys.argv[2], sys.argv[3]
    subprocess.run(["xdg-mime", "default", did] + KINDS[kind])
    if kind == "browser":
        subprocess.run(["xdg-settings", "set", "default-web-browser", did], stderr=subprocess.DEVNULL)
    sys.exit(0)

home = os.path.expanduser("~")
dirs = [f"{home}/.local/share/applications", f"{home}/.local/share/flatpak/exports/share/applications",
        "/var/lib/flatpak/exports/share/applications", "/usr/local/share/applications", "/usr/share/applications"]
lang = (os.environ.get("LANG") or "en").split(".")[0]
entries, seen = [], set()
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
        if e.get("Hidden", "").lower() == "true":
            continue
        mimes = set(m for m in e.get("MimeType", "").split(";") if m)
        name = e.get(f"Name[{lang}]") or e.get(f"Name[{lang.split('_')[0]}]") or e.get("Name") or did
        entries.append({"id": did, "name": name, "icon": e.get("Icon", ""), "mimes": mimes, "nodisplay": e.get("NoDisplay", "").lower() == "true"})
out = {}
for kind, mimes in KINDS.items():
    cur = subprocess.run(["xdg-mime", "query", "default", mimes[0]], capture_output=True, text=True).stdout.strip()
    apps = [{"id": x["id"], "name": x["name"], "icon": x["icon"]} for x in entries if mimes[0] in x["mimes"] and (not x["nodisplay"] or x["id"] == cur)]
    out[kind] = {"current": cur, "apps": sorted(apps, key=lambda a: a["name"].lower())}
print(json.dumps(out, ensure_ascii=False))
