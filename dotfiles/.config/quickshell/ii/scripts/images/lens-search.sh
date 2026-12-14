#!/usr/bin/env bash
# Search an image with Google Lens: upload it straight to Lens (no third-party
# image host) and open the results page Lens redirects to.
# Usage: lens-search.sh <image>
img="$1"
[ -f "$img" ] || { notify-send -a Shell "Google Lens" "Файл не найден"; exit 1; }

ua='Mozilla/5.0 (X11; Linux x86_64; rv:140.0) Gecko/20100101 Firefox/140.0'
url=$(curl -s -m 30 -o /dev/null -w '%{redirect_url}' -A "$ua" \
    -F "encoded_image=@${img};type=image/png" \
    "https://lens.google.com/v3/upload?hl=ru&re=df&st=$(date +%s%3N)&ep=gsbubb")

if [ -z "$url" ]; then
    notify-send -a Shell "Google Lens" "Не удалось отправить картинку — проверь интернет"
    exit 1
fi
xdg-open "$url"
