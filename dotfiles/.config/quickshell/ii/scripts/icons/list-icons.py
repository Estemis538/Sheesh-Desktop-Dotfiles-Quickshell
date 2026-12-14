#!/usr/bin/env python3
"""Icon browser backend for the desktop shortcut editor.

  list-icons.py --themes   -> JSON [{"id", "name", "current"}]
  list-icons.py THEME_ID   -> JSON [[name, context, path], ...]  (best file per icon name)
  list-icons.py --all      -> JSON [[name, context, path, theme_id], ...]  (all themes)

THEME_ID is a theme folder name (merged across all icon roots) or "pixmaps".
"""
import configparser
import json
import os
import re
import sys

HOME = os.path.expanduser("~")
ICON_ROOTS = [
    os.path.join(HOME, ".local/share/icons"),
    os.path.join(HOME, ".icons"),
    os.path.join(HOME, ".local/share/flatpak/exports/share/icons"),
    "/var/lib/flatpak/exports/share/icons",
    "/usr/local/share/icons",
    "/usr/share/icons",
]
EXTS = (".svg", ".svgz", ".png", ".xpm")
CONTEXTS = {
    "apps": "apps", "applications": "apps",
    "places": "places", "devices": "devices",
    "mimetypes": "mimetypes", "mimes": "mimetypes",
    "actions": "actions", "status": "status",
    "categories": "categories", "emblems": "emblems",
    "emotes": "emotes", "emoticons": "emotes",
    "animations": "other", "intl": "other", "panel": "status",
}


def current_theme():
    for path, section in ((os.path.join(HOME, ".config/kdeglobals"), "Icons"),
                          (os.path.join(HOME, ".config/qt6ct/qt6ct.conf"), "Appearance")):
        try:
            cp = configparser.ConfigParser(interpolation=None, strict=False)
            cp.read(path)
            v = cp.get(section, "Theme" if section == "Icons" else "icon_theme", fallback="")
            if v:
                return v
        except Exception:
            pass
    return ""


def theme_dirs(theme_id):
    return [os.path.join(r, theme_id) for r in ICON_ROOTS if os.path.isdir(os.path.join(r, theme_id))]


def has_icons(full):
    for dirpath, dirnames, files in os.walk(full, followlinks=True):
        if "cursors" in dirnames:
            dirnames.remove("cursors")
        if any(f.endswith(EXTS) for f in files):
            return True
    return False


def themes():
    cur = current_theme()
    seen = {}
    for root in ICON_ROOTS:
        if not os.path.isdir(root):
            continue
        for d in sorted(os.listdir(root)):
            full = os.path.join(root, d)
            if d in seen or not os.path.isdir(full) or d == "default" or "cursor" in d.lower():
                continue
            dirs = theme_dirs(d)
            if not any(has_icons(x) for x in dirs):
                continue
            name = d
            for x in dirs:
                index = os.path.join(x, "index.theme")
                if os.path.isfile(index):
                    cp = configparser.ConfigParser(interpolation=None, strict=False)
                    try:
                        cp.read(index)
                        name = cp.get("Icon Theme", "Name", fallback=d)
                        break
                    except Exception:
                        pass
            seen[d] = {"id": d, "name": name, "current": d == cur}
    out = sorted(seen.values(), key=lambda t: (not t["current"], t["name"].lower()))
    if os.path.isdir("/usr/share/pixmaps"):
        out.append({"id": "pixmaps", "name": "Pixmaps (/usr/share/pixmaps)", "current": False})
    return out


def score(path):
    """Higher is better: scalable first, then the biggest raster size."""
    if path.endswith((".svg", ".svgz")):
        return 100000 - (1000 if "symbolic" in path else 0)
    m = re.findall(r"(\d+)(?:x\d+)?(?:@(\d)x)?", path)
    best = 0
    for size, mul in m:
        try:
            best = max(best, int(size) * (int(mul) if mul else 1))
        except ValueError:
            pass
    return min(best, 4096)


def list_theme(theme_id):
    dirs = ["/usr/share/pixmaps"] if theme_id == "pixmaps" else theme_dirs(theme_id)
    best = {}
    for theme_dir in dirs:
        for dirpath, dirnames, files in os.walk(theme_dir, followlinks=True):
            if "cursors" in dirnames:
                dirnames.remove("cursors")
            ctx = "other"
            for part in dirpath[len(theme_dir):].lower().split("/"):
                if part in CONTEXTS:
                    ctx = CONTEXTS[part]
                    break
            for f in files:
                if not f.endswith(EXTS):
                    continue
                name = f.rsplit(".", 1)[0]
                path = os.path.join(dirpath, f)
                s = score(path)
                cur = best.get(name)
                if cur is None or s > cur[0]:
                    best[name] = (s, ctx, path)
    return sorted(([n, v[1], v[2]] for n, v in best.items()), key=lambda e: e[0])


def cached_list(theme_id):
    """Theme listings are cached until any of the theme's top folders change."""
    dirs = ["/usr/share/pixmaps"] if theme_id == "pixmaps" else theme_dirs(theme_id)
    stamp = max((os.path.getmtime(d) for d in dirs), default=0)
    cache_dir = os.path.join(os.environ.get("XDG_CACHE_HOME", os.path.join(HOME, ".cache")), "quickshell", "icon-browser")
    cache = os.path.join(cache_dir, re.sub(r"[^A-Za-z0-9_.-]", "_", theme_id) + ".json")
    try:
        if os.path.getmtime(cache) >= stamp:
            with open(cache) as fh:
                return fh.read()
    except OSError:
        pass
    text = json.dumps(list_theme(theme_id), ensure_ascii=False)
    try:
        os.makedirs(cache_dir, exist_ok=True)
        with open(cache, "w") as fh:
            fh.write(text)
    except OSError:
        pass
    return text


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "--themes":
        print(json.dumps(themes()))
    elif len(sys.argv) > 1 and sys.argv[1] == "--all":
        # Every theme at once: [name, context, path, theme_id]
        out = []
        for t in themes():
            for e in json.loads(cached_list(t["id"])):
                out.append([e[0], e[1], e[2], t["id"]])
        # Same icon from different themes side by side
        out.sort(key=lambda e: (e[0].lower(), e[3].lower()))
        print(json.dumps(out, ensure_ascii=False))
    elif len(sys.argv) > 1:
        print(cached_list(sys.argv[1]))
    else:
        print(__doc__)
