# Sheesh Desktop — Hyprland + Quickshell dotfiles

Мой рабочий стол на **Hyprland** (Lua-конфиг) и **Quickshell**, основанный на
[illogical-impulse от end-4](https://github.com/end-4/dots-hyprland) и сильно доработанный.
Для **Arch Linux** и **CachyOS**.

> 🇬🇧 English: see [below](#english).

## ✨ Что внутри

- **Таскбар и док** в стиле Windows/macOS, всплывающий индикатор рабочих столов (активный — широкая «таблетка»)
- **Виджеты на рабочем столе**: заметки/задачи Obsidian, экранное время, часы, погода, музыка, фото-рамки и виджеты в стиле macOS (диск, сеть, процессор, стикеры, задачи, обратный отсчёт…); галерея с перетаскиванием, каждый виджет можно показывать **на нескольких выбранных рабочих столах**
- **«Параметры»** (`Super + T`): приложение настроек в духе Windows — сеть, Bluetooth, звук, экран, питание, хранилище, приложения по умолчанию, автозагрузка, обновления, службы и логи
- **Эффект глубины** (как на iPhone): часы между фото и вырезанным объектом — на рабочем столе и на экране блокировки
- **Ярлыки на рабочем столе** с папками, корзиной, редактором и выбором иконок из всех тем
- **Win+B**: ИИ-чат (OpenRouter / OpenAI / локальные модели), переводчик, плеер с **текстом песни** (подсветка текущей строки) и обложками
- **Поиск** (Super): приложения, калькулятор, Google Lens, распознавание музыки, очистка буфера обмена
- Цветовая тема генерируется из обоев (matugen + Material You) — для шелла, GTK, Qt, kitty, fuzzel
- Плагины Hyprland: **hyprbars** (заголовки окон), **hyprtasking** (обзор рабочих столов)

## 📦 Установка

Одна команда — всё скачается, установится и настроится.

### 🐧 CachyOS

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/Estemis538/Sheesh-Desktop-Dotfiles-Quickshell/main/setup.sh)
```

### 🏔️ Arch Linux

Нужен установленный Arch с обычным пользователем и рабочим `sudo`. Проще всего поставить через `archinstall`:
профиль **Minimal**, сеть **NetworkManager**, звук **PipeWire**, пользователь — **администратор (sudo)**.
Потом войди под своим пользователем (в TTY, графика не нужна) и выполни:

```bash
sudo pacman -Syu --needed curl && bash <(curl -fsSL https://raw.githubusercontent.com/Estemis538/Sheesh-Desktop-Dotfiles-Quickshell/main/setup.sh)
```

На Arch установщик дополнительно сам:
- предложит **драйвер NVIDIA** (`nvidia-open-dkms` + заголовки ядра), если видеокарта NVIDIA и драйвера нет — на CachyOS он уже стоит;
- включит **NetworkManager** (через него работают Wi-Fi и сеть в панели), если сеть не настроена другим способом;
- поставит **yay** для AUR и, если выбран Steam, включит репозиторий **multilib**;
- предложит экран входа **SDDM**, если его нет — после перезагрузки выбери сеанс **Hyprland**.

> Для видеокарт NVIDIA GTX 900/1000 и старше драйвер `nvidia-open` не подходит — поставь `nvidia-580xx-dkms` из AUR.

Откроется меню установки (как в установщиках Arch-дистрибутивов): там видно, **сколько места всё займёт**,
можно выбрать компоненты и **какие приложения скачать** — Firefox, Obsidian, Spotify, Chromium и другие.
Перед установкой показывается итог: сколько займёт именно на твоём компьютере и сколько свободно на диске.
Нужно будет только ввести пароль `sudo`. Без вопросов: добавь в конец ` --yes`.
Повторный запуск той же команды **обновляет** конфиги до последней версии.

### 💾 Сколько весит

| Что | На диске | Скачать |
|---|---|---|
| Sheesh Desktop (оболочка, ~125 пакетов + зависимости, AUR, Python, шрифты, обои) | **~4,1 ГБ** | ~1,2 ГБ |
| Драйвер NVIDIA (только Arch, если нужен) | ~1,4 ГБ | ~420 МБ |
| Только конфиги (`--skip-deps`) | ~30 МБ | — |

Это поверх **чистого** Arch из `archinstall` (сам Arch ещё ~1,2 ГБ). На CachyOS или если Hyprland/KDE уже стоят — меньше:
что уже установлено, второй раз не ставится. Точную цифру для твоего компьютера установщик покажет перед началом.

### 📱 Приложения на выбор

Ничего из этого не обязательно — отметь в меню то, что нужно (размер — вместе с зависимостями):

| Приложение | Размер | | Приложение | Размер |
|---|---|---|---|---|
| Firefox *(отмечен по умолчанию)* | 310 МБ | | Steam ¹ | 2 ГБ |
| Chromium | 455 МБ | | VS Code (OSS) | 1,1 ГБ |
| Zen Browser | 460 МБ | | LibreOffice | 550 МБ |
| Obsidian | 360 МБ | | Thunderbird | 335 МБ |
| Telegram | 195 МБ | | mpv | 13 МБ |
| Discord ² | 13 МБ | | VLC | 61 МБ |
| Spotify ² | 14 МБ | | OBS Studio | 420 МБ |
| SoundCloud | 64 МБ | | GIMP | 236 МБ |

¹ Steam сам включит репозиторий multilib и докачает ~1 ГБ при первом запуске.
² Discord и Spotify докачивают себя при первом запуске (~300 МБ).
Список — в [`packages/apps.txt`](packages/apps.txt), его легко дополнить.

<details><summary>Вручную, через git clone</summary>

```bash
git clone https://github.com/Estemis538/Sheesh-Desktop-Dotfiles-Quickshell
cd Sheesh-Desktop-Dotfiles-Quickshell
./install.sh
```
</details>

Установщик:

1. ставит пакеты из официальных репозиториев (`packages/repo.txt`) и AUR (`packages/aur.txt`; если нет `yay`/`paru` — поставит `yay`);
2. создаёт Python-окружение для скриптов цвета и картинок (`~/.local/state/quickshell/.venv`);
3. ставит шрифт Google Sans Flex;
4. **сохраняет твои старые конфиги** в `~/.config/sheesh-backup-<дата>/` и копирует новые;
5. включает NVIDIA-переменные, **только если у тебя видеокарта NVIDIA**; включает Bluetooth; если нет экрана входа — ставит и включает **SDDM**;
6. кладёт обои в `~/Pictures/Wallpapers/Sheesh/` — 5 пресетов эффекта глубины (обои + вырезанный объект `*.subject.png`): Windows 11 Light/Dark, Abstract Light, Aesthetic Cat, Mountain;
7. при первом входе в Hyprland сам соберёт плагины (откроется терминал — `hyprpm` может спросить пароль) и сгенерирует цвета темы.

Потом выйди из сессии и выбери **Hyprland** (или перезагрузись).

Опции:

| Опция | Что делает |
|---|---|
| `--yes` | без вопросов (из приложений — только Firefox) |
| `--apps=firefox,obsidian,spotify` | сразу выбрать приложения (`all` — все, `none` — ни одного) |
| `--keybinds=windows` | сочетания клавиш: `sheesh`, `windows` или `keep` (оставить как есть) |
| `--skip-deps` | только конфиги, без пакетов |
| `--no-plugins` | без плагинов Hyprland |
| `--no-menu` | простые вопросы y/n вместо меню |

Например, всё автоматически с нужными приложениями:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/Estemis538/Sheesh-Desktop-Dotfiles-Quickshell/main/setup.sh) --yes --apps=firefox,obsidian,spotify,chromium
```

### Что копируется

| Папка | Что это |
|---|---|
| `~/.config/quickshell/ii` | сам шелл |
| `~/.config/hypr` | Hyprland: `hyprland/` (база) + `custom/` (мои настройки, правила окон, бинды, плагины) |
| `~/.config/illogical-impulse` | настройки шелла |
| `~/.config/kitty`, `fish`, `fuzzel`, `matugen`, `Kvantum`, `qt6ct` | терминал, оболочка, лаунчер, темы |

## ⌨️ Сочетания клавиш

При установке можно выбрать один из трёх вариантов (или `--keybinds=sheesh|windows|keep`):

| Вариант | Что это |
|---|---|
| **Sheesh** *(по умолчанию)* | авторские сочетания — таблица ниже |
| **Windows** | всё, что есть в Windows, работает так же; остальное — как в Sheesh |
| **Как есть** | твои текущие сочетания Hyprland не трогаются; если своих нет — стандартные Hyprland |

<details><summary>Вариант «Windows»</summary>

| Клавиши | Действие |
|---|---|
| `Win` | поиск (как «Пуск») |
| `Win + S` / `Win + Q` / `Win + R` | поиск / выполнить |
| `Win + E` | проводник (файлы) |
| `Win + I` | «Параметры» |
| `Win + A` / `Win + N` | быстрые настройки / уведомления |
| `Win + W` / `Win + C` | виджеты / ИИ-чат (Copilot) |
| `Win + V` | журнал буфера обмена |
| `Win + .` | эмодзи |
| `Win + D` | показать рабочий стол (ещё раз — вернуть окна) |
| `Win + M` / `Win + Shift + M` | свернуть все / вернуть |
| `Win + ↑` / `Win + ↓` | развернуть / восстановить или свернуть |
| `Win + ←` / `Win + →` | прикрепить окно влево / вправо |
| `Win + Shift + ←/→` | перенести окно на другой монитор |
| `Win + Tab` | представление задач |
| `Win + Ctrl + D` / `Win + Ctrl + ←/→` | новый рабочий стол / переключить стол |
| `Alt + Tab` | переключение окон |
| `Win + Shift + S` / `PrtScn` | ножницы (скриншот области) |
| `Win + PrtScn` | скриншот экрана в «Изображения/Screenshots» |
| `Win + Alt + R` / `Win + G` | запись экрана / оверлей |
| `Win + L` | заблокировать |
| `Win + X` | меню питания |
| `Win + Space` | сменить раскладку |
| `Win + U` / `Win + Pause` | спец. возможности / о системе |
| `Win + Ctrl + O` | экранная клавиатура |
| `Win + Alt + K` | выключить микрофон |
| `Win + +` / `Win + -` | лупа |
| `Ctrl + Shift + Esc` / `Ctrl + Alt + Del` | диспетчер задач / меню сеанса |

Сочетания Sheesh, которые заняла Windows-раскладка, переехали: музыка — `Win + Alt + ←/↓/→`,
браузер — `Win + Shift + W`, обзор всех столов — `Win + Alt + Space`. Файл: `~/.config/hypr/custom/presets/windows.lua`.
</details>

Сменить вариант потом: создай/удали `~/.config/hypr/custom/keybinds_preset.lua`
со строкой `require("custom.presets.windows")`, либо запусти установщик ещё раз с `--skip-deps --keybinds=...`.

### Sheesh (по умолчанию)


| Клавиши | Действие |
|---|---|
| `Super` | поиск |
| `Super + /` | **все сочетания клавиш** |
| `Super + B` / `Super + N` | левая / правая панель |
| `Super + Enter` | терминал |
| `Super + R` | файлы |
| `Super + T` | «Параметры» |
| `Super + W` | браузер |
| `Super + V` | буфер обмена |
| `Super + .` | эмодзи |
| `Super + H` | ночной режим экрана |
| `Ctrl + Shift + S` | скриншот области |
| `Super + Shift + A` | распознать текст с экрана |
| `Ctrl + Alt + Del` | меню сессии |

ПКМ по рабочему столу — меню (обои, галерея и менеджер виджетов, ярлыки, «Скрыть всё»).
ПКМ по виджету — размер, тема, **на каких рабочих столах показывать**, убрать с рабочего стола.

## 🔄 Обновить / откатить

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/Estemis538/Sheesh-Desktop-Dotfiles-Quickshell/main/setup.sh) --skip-deps   # обновить конфиги
cp -a ~/.config/sheesh-backup-<дата>/* ~/.config/   # вернуть старые
```

## 🙏 Благодарности

- Шелл основан на [end-4/dots-hyprland](https://github.com/end-4/dots-hyprland) (illogical-impulse), GPL-3.0
- Обои: фото [Sebastian Svenson](https://unsplash.com/photos/d2w-_1LJioQ) и [Antony Sklivagkos](https://unsplash.com/photos/iTYShprNeRE) с Unsplash ([лицензия Unsplash](https://unsplash.com/license))
- Обои Windows 11 (светлые и тёмные) — © Microsoft; «AestheticCat» — автор неизвестен. Лежат здесь только для пресетов эффекта глубины; если вы правообладатель и против — напишите в Issues, уберу
- Тексты песен — [LRCLIB](https://lrclib.net)
- Шрифты часов — Google Fonts, [SIL OFL 1.1](https://openfontlicense.org)

## 📄 Лицензия

**GPL-3.0** (как и оригинальный проект end-4, от которого этот конфиг производный) — см. [LICENSE](LICENSE).

---

## English

My **Hyprland** (Lua config) + **Quickshell** desktop, based on
[end-4's illogical-impulse](https://github.com/end-4/dots-hyprland) with many additions:
taskbar & dock, desktop widgets (Obsidian notes, screen time, clock, weather, music),
iPhone-style depth-effect clock (desktop and lock screen), desktop shortcuts,
AI chat / translator / music player with synced lyrics, Material You colours from the wallpaper,
and the **hyprbars** and **hyprtasking** plugins.

**Install, one command** (CachyOS; on Arch install from `archinstall` with the Minimal profile,
NetworkManager, PipeWire and a sudo user first — the installer then also offers the NVIDIA driver and enables NetworkManager):

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/Estemis538/Sheesh-Desktop-Dotfiles-Quickshell/main/setup.sh)
```

A menu lets you pick components and optional apps (Firefox, Chromium, Obsidian, Spotify, Telegram,
Discord, Steam, VS Code…) and shows how much disk space it all needs on your machine before installing.
On top of a fresh Arch install the desktop takes **~4.1 GB** (~1.2 GB download); apps are extra.
Keybinds: pick Sheesh (default), **Windows-like** (every Windows shortcut works the same, the rest stays Sheesh) or keep your current Hyprland binds — `--keybinds=sheesh|windows|keep`.
Add ` --yes` for an unattended install, `--apps=firefox,obsidian` to pick apps up front; run it again to update.

The installer installs the packages (official repos + AUR), a Python venv and fonts,
backs up your existing configs to `~/.config/sheesh-backup-<date>/`, copies the dotfiles,
enables NVIDIA env vars only on NVIDIA GPUs, and on your first Hyprland login builds the plugins
and generates the colour theme. Press `Super + /` for all keybinds.

Licence: GPL-3.0 (derived from end-4/dots-hyprland). Wallpapers: two from Unsplash (Unsplash licence); Windows 11 wallpapers © Microsoft and the "Aesthetic Cat" image (unknown author) are included only for the depth-effect presets and will be removed on request.
