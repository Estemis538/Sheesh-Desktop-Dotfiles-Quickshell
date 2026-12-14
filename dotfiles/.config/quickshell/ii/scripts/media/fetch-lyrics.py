#!/usr/bin/env python3
"""Find lyrics for a track on LRCLIB (free, no key) and print them as JSON.

Usage: fetch-lyrics.py <artist> <title> <duration-seconds>
Output: {"synced": [[seconds, "line"], ...], "plain": "..."}  or  {"none": true}
Tries several query variants (SoundCloud titles are messy: "Artist - Song (prod. x)",
artist fields like "Асик, Asik") and prefers synced lyrics whose duration matches.
"""
import json
import re
import sys
import urllib.parse
import urllib.request

API = "https://lrclib.net/api/search"
UA = "quickshell-lyrics (https://github.com/quickshell-mirror/quickshell)"


def clean(s: str) -> str:
    s = re.sub(r"\([^)]*\)|\[[^\]]*\]", " ", s)
    s = re.sub(r"\b(prod\.?|slowed|reverb|sped up|official (music )?video|lyrics?|remix)\b.*", " ", s, flags=re.I)
    s = re.sub(r"[|•]+", " ", s)
    return re.sub(r"\s+", " ", s).strip(" -–—")


def search(q: str):
    url = API + "?" + urllib.parse.urlencode({"q": q})
    req = urllib.request.Request(url, headers={"User-Agent": UA})
    try:
        with urllib.request.urlopen(req, timeout=10) as r:
            return json.load(r)
    except Exception:
        return []


def parse_lrc(text: str):
    out = []
    for line in text.splitlines():
        stamps = re.findall(r"\[(\d+):(\d+(?:\.\d+)?)\]", line)
        words = re.sub(r"\[[^\]]*\]", "", line).strip()
        for m, s in stamps:
            out.append([int(m) * 60 + float(s), words])
    out.sort(key=lambda x: x[0])
    return out


def main():
    artist = sys.argv[1] if len(sys.argv) > 1 else ""
    title = sys.argv[2] if len(sys.argv) > 2 else ""
    try:
        duration = float(sys.argv[3]) if len(sys.argv) > 3 else 0
    except ValueError:
        duration = 0

    t = clean(title)
    # "Artist - Song" packed into the title
    t_song = t.split(" - ", 1)[1].strip() if " - " in t else t
    artists = [a.strip() for a in re.split(r"[,&/]|\bfeat\.?|\bft\.?", artist) if a.strip()]

    queries = []
    for a in artists[:3]:
        queries.append(f"{a} {t_song}")
    queries += [t, t_song]
    seen = set()

    best, best_score = None, None
    for q in queries:
        if not q or q.lower() in seen:
            continue
        seen.add(q.lower())
        for r in search(q)[:8]:
            if not (r.get("syncedLyrics") or r.get("plainLyrics")):
                continue
            score = 0.0
            if duration > 0 and r.get("duration"):
                score += abs(float(r["duration"]) - duration)
            if not r.get("syncedLyrics"):
                score += 30  # plain text only: worse than any close synced match
            if best_score is None or score < best_score:
                best, best_score = r, score
        if best is not None and best_score is not None and best_score <= 3:
            break  # good synced match, stop asking

    # A match whose length is way off is probably another song
    if best is None or (duration > 0 and best_score is not None and best_score > 40):
        print(json.dumps({"none": True}))
        return
    print(json.dumps({
        "synced": parse_lrc(best.get("syncedLyrics") or ""),
        "plain": best.get("plainLyrics") or "",
    }, ensure_ascii=False))


if __name__ == "__main__":
    main()
