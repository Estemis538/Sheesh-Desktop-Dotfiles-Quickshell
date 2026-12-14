# Sheesh Desktop — Hyprland + Quickshell dotfiles

Мой рабочий стол на **Hyprland** (Lua-конфиг) и **Quickshell**, основанный на
[illogical-impulse от end-4](https://github.com/end-4/dots-hyprland) и сильно доработанный.
Для **Arch Linux** и **CachyOS**.

> 🇬🇧 English: see [below](#english).

## ✨ Что внутри

- **Таскбар и док** в стиле Windows/macOS, всплывающий индикатор рабочих столов (активный — широкая «таблетка»)
- **Виджеты на рабочем столе**: заметки/задачи Obsidian, экранное время по приложениям, часы, погода, музыка
- **Эффект глубины** (как на iPhone): часы между фото и вырезанным объектом — на рабочем столе и на экране блокировки
- **Ярлыки на рабочем столе** с папками, корзиной, редактором и выбором иконок из всех тем
- **Win+B**: ИИ-чат (OpenRouter / OpenAI / локальные модели), переводчик, плеер с **текстом песни** (подсветка текущей строки) и обложками
- **Поиск** (Super): приложения, калькулятор, Google Lens, распознавание музыки, очистка буфера обмена
- Цветовая тема генерируется из обоев (matugen + Material You) — для шелла, GTK, Qt, kitty, fuzzel
- Плагины Hyprland: **hyprbars** (заголовки окон), **hyprtasking** (обзор рабочих столов)

## 📦 Установка

Одна команда — всё скачается, установится и настроится:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/Estemis538/Sheesh-Desktop-Dotfiles-Quickshell/main/setup.sh)
```

Нужно будет только ввести пароль `sudo` и подтвердить установку пакетов. Без вопросов: добавь в конец ` --yes`.
Повторный запуск той же команды **обновляет** конфиги до последней версии.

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

Опции: `--skip-deps` (только конфиги), `--no-plugins`, `--yes` (без вопросов).

### Что копируется

| Папка | Что это |
|---|---|
| `~/.config/quickshell/ii` | сам шелл |
| `~/.config/hypr` | Hyprland: `hyprland/` (база) + `custom/` (мои настройки, правила окон, бинды, плагины) |
| `~/.config/illogical-impulse` | настройки шелла |
| `~/.config/kitty`, `fish`, `fuzzel`, `matugen`, `Kvantum`, `qt6ct` | терминал, оболочка, лаунчер, темы |

## ⌨️ Основные клавиши

| Клавиши | Действие |
|---|---|
| `Super` | поиск |
| `Super + /` | **все сочетания клавиш** |
| `Super + B` / `Super + N` | левая / правая панель |
| `Super + Enter` | терминал |
| `Super + R` | файлы |
| `Super + W` | браузер |
| `Super + V` | буфер обмена |
| `Super + .` | эмодзи |
| `Super + H` | ночной режим экрана |
| `Ctrl + Shift + S` | скриншот области |
| `Super + Shift + A` | распознать текст с экрана |
| `Ctrl + Alt + Del` | меню сессии |

ПКМ по рабочему столу — меню (обои, менеджер виджетов, ярлыки, «Скрыть всё»), ПКМ по виджету — скрыть/закрепить.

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

**Install (Arch / CachyOS), one command:**

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/Estemis538/Sheesh-Desktop-Dotfiles-Quickshell/main/setup.sh)
```

Add ` --yes` for an unattended install; run it again to update.

The installer installs the packages (official repos + AUR), a Python venv and fonts,
backs up your existing configs to `~/.config/sheesh-backup-<date>/`, copies the dotfiles,
enables NVIDIA env vars only on NVIDIA GPUs, and on your first Hyprland login builds the plugins
and generates the colour theme. Press `Super + /` for all keybinds.

Licence: GPL-3.0 (derived from end-4/dots-hyprland). Wallpapers: two from Unsplash (Unsplash licence); Windows 11 wallpapers © Microsoft and the "Aesthetic Cat" image (unknown author) are included only for the depth-effect presets and will be removed on request.
