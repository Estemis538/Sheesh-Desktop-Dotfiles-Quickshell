#!/usr/bin/env python3
"""
Fast translator script using Google Translate's unofficial gtx API.
~2x faster than trans shell script because it skips the heavy awk/gawk startup.

Usage: translate.py <text> <source_lang> <target_lang>
  source_lang: 'auto' or language code like 'en', 'ru', 'kk'
  target_lang: language code like 'en', 'ru', 'kk'
"""

import sys
import os
import re
import json
import subprocess
import urllib.request
import urllib.parse

CACHE = os.path.join(os.environ.get("XDG_CACHE_HOME", os.path.expanduser("~/.cache")),
                     "quickshell", "translate-langs.json")


def _language_table() -> dict:
    """name (English or native, lowercased) -> code, from `trans -list-all` (cached)."""
    try:
        with open(CACHE) as fh:
            return json.load(fh)
    except Exception:
        pass
    table = {}
    try:
        out = subprocess.run(["trans", "-list-all", "-no-bidi"], capture_output=True, text=True, timeout=15).stdout
        for line in out.splitlines():
            parts = re.split(r"\s{2,}", line.strip())
            if len(parts) >= 2:
                code = parts[0]
                table[code.lower()] = code
                for name in parts[1:]:
                    table[name.strip().lower()] = code
        os.makedirs(os.path.dirname(CACHE), exist_ok=True)
        with open(CACHE, "w") as fh:
            json.dump(table, fh, ensure_ascii=False)
    except Exception:
        pass
    return table


def to_code(lang: str) -> str:
    """The UI stores language *names* ("English", "Русский"); Google needs codes ("en", "ru").
    Unknown names would make Google silently return the text untranslated."""
    lang = (lang or "").strip()
    if not lang or lang.lower() == "auto":
        return "auto"
    if re.fullmatch(r"[a-z]{2,3}(-[A-Za-z]{2,4})?", lang):
        return lang
    return _language_table().get(lang.lower(), lang)


def translate(text: str, src: str, tgt: str) -> str:
    url = (
        "https://translate.googleapis.com/translate_a/single"
        f"?client=gtx&sl={urllib.parse.quote(src)}&tl={urllib.parse.quote(tgt)}"
        f"&dt=t&q={urllib.parse.quote(text)}"
    )
    req = urllib.request.Request(
        url,
        headers={"User-Agent": "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36"}
    )
    with urllib.request.urlopen(req, timeout=8) as resp:
        data = json.loads(resp.read().decode("utf-8"))
    # data[0] is a list of [translated_chunk, original_chunk, ...]
    return "".join(part[0] for part in data[0] if part and part[0])

if __name__ == "__main__":
    if len(sys.argv) < 4:
        print("Usage: translate.py <text> <source_lang> <target_lang>", file=sys.stderr)
        sys.exit(1)

    text = sys.argv[1]
    src_name, tgt_name = sys.argv[2], sys.argv[3]
    src  = to_code(src_name)
    tgt  = to_code(tgt_name)

    if not text.strip():
        sys.exit(0)

    try:
        result = translate(text.strip(), src, tgt)
        print(result)
    except Exception as e:
        # Fall back to trans if something goes wrong
        try:
            out = subprocess.run(
                ["trans", "-brief", "-no-bidi",
                 f"-source={src}", f"-target={tgt}", text],
                capture_output=True, text=True, timeout=10
            )
            print(out.stdout.strip())
        except Exception:
            print(f"Error: {e}", file=sys.stderr)
            sys.exit(1)
