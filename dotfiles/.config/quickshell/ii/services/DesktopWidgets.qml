pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.modules.common

/*
 * Desktop widget registry + widget edit mode.
 *
 * Every desktop widget lives either on the desktop or in the gallery (the sheet that slides
 * up in edit mode). Singleton widgets (clock, weather, ...) are in the gallery while their
 * config entry is disabled; photo frames are instances in background.widgets.photos and the
 * gallery always offers empty frame templates for them.
 *
 * Gallery item ids:  "<catalog id>" for singleton widgets (variants: "weatherCard:wide"),
 *                    "photo:new:<size>" for photo templates, "photo:<id>" for a removed frame.
 * Desktop widget ids: config entry name ("clock", "weatherCard"), "photo_<id>" for frames.
 */
Singleton {
    id: root

    // ───────────── edit mode ─────────────
    property bool editMode: false
    property string editScreen: ""          // screen the gallery is shown on
    property string filter: Config.options.background.widgetGallery.lastCategory || "all"
    // Items dropped into the gallery while the current filter is shown: they stay visible
    // in that filter (so a misplaced drop can be undone) until the filter changes.
    property var stickyIds: []
    // A widget/tile is being dragged somewhere on screen
    property string draggingId: ""
    property bool dragOverGallery: false
    property bool desktopDragging: false   // a widget on the desktop is being moved
    // Desktop widget drags (window coords), handled by the Background of that window
    signal widgetDragMoved(string widgetId, var window, real x, real y)
    signal widgetDragReleased(string widgetId, var window, real x, real y)
    signal photoPickRequested(string photoId)

    onFilterChanged: {
        stickyIds = [];
        Config.options.background.widgetGallery.lastCategory = filter;
    }
    onEditModeChanged: if (!editMode) { stickyIds = []; draggingId = ""; dragOverGallery = false; desktopDragging = false; }

    function enterEdit(screenName) {
        editScreen = screenName || (Quickshell.screens[0]?.name ?? "");
        editMode = true;
    }
    function exitEdit() { editMode = false; }
    function toggleEdit(screenName) { if (editMode) exitEdit(); else enterEdit(screenName); }

    // ───────────── catalog ─────────────
    readonly property var categories: [
        { id: "all", label: "Все", icon: "apps" },
        { id: "favorites", label: "Избранное", icon: "star" },
        { id: "clock", label: "Время", icon: "schedule" },
        { id: "weather", label: "Погода", icon: "partly_cloudy_day" },
        { id: "music", label: "Музыка", icon: "music_note" },
        { id: "photo", label: "Фото", icon: "photo" },
        { id: "notes", label: "Заметки", icon: "edit_note" },
        { id: "system", label: "Система", icon: "monitoring" },
    ]

    readonly property var photoSizes: ({
        "small": { w: 170, h: 170, label: "Маленькое" },
        "wide": { w: 360, h: 170, label: "Широкое" },
        "tall": { w: 250, h: 360, label: "Вертикальное" },
        "large": { w: 360, h: 360, label: "Большое" },
    })

    // ───────────── macOS-like widget types (instances) ─────────────
    readonly property var instanceSizes: ({
        "small": { w: 170, h: 170, label: "S", name: "Маленький" },
        "medium": { w: 360, h: 170, label: "M", name: "Средний" },
        "large": { w: 360, h: 376, label: "L", name: "Большой" },
    })
    readonly property var themeOption: { "key": "theme", "label": "Оформление", "kind": "choice", "def": "dark",
        "choices": [["dark", "Тёмное"], ["light", "Светлое"], ["glass", "Стекло"], ["accent", "Акцент"]] }
    // options: { key, label, kind: choice|text|toggle|number|file|folder, def, choices, from, to }
    readonly property var instanceTypes: [
        { type: "analogClock", category: "clock", title: "Часы", subtitle: "Аналоговые", icon: "schedule", sizes: ["small"],
            options: [{ key: "numbers", label: "Цифры на циферблате", kind: "toggle", def: true }, { key: "seconds", label: "Секундная стрелка", kind: "toggle", def: true }] },
        { type: "worldClock", category: "clock", title: "Мировые часы", subtitle: "4 города", icon: "public", sizes: ["medium"],
            options: [{ key: "cities", label: "Города (название=смещение UTC; ...)", kind: "text", def: "Лондон=0; Нью-Йорк=-5; Токио=9; Дубай=4" }] },
        { type: "calendar", category: "clock", title: "Календарь", subtitle: "Дата и месяц", icon: "calendar_month", sizes: ["small", "medium", "large"], options: [] },
        { type: "countdown", category: "clock", title: "Обратный отсчёт", subtitle: "Дней до события", icon: "hourglass_top", sizes: ["small"],
            options: [{ key: "title", label: "Событие", kind: "text", def: "Новый год" }, { key: "date", label: "Дата (ГГГГ-ММ-ДД)", kind: "text", def: "2027-01-01" }] },
        { type: "pomodoro", category: "clock", title: "Помодоро", subtitle: "Фокус-таймер", icon: "timer", sizes: ["small"], options: [] },
        { type: "sun", category: "weather", title: "Солнце", subtitle: "Восход и закат", icon: "wb_twilight", sizes: ["small"], options: [] },
        { type: "nowPlaying", category: "music", title: "Сейчас играет", subtitle: "Плеер", icon: "play_circle", sizes: ["small", "medium", "large"], options: [] },
        { type: "vinyl", category: "music", title: "Винил", subtitle: "Крутится под музыку", icon: "album", sizes: ["small", "medium"], options: [] },
        { type: "visualizer", category: "music", title: "Визуализатор", subtitle: "Эквалайзер", icon: "equalizer", sizes: ["medium", "large"], options: [] },
        { type: "volume", category: "music", title: "Громкость", subtitle: "Колёсико мыши", icon: "volume_up", sizes: ["small"], options: [] },
        { type: "slideshow", category: "photo", title: "Слайд-шоу", subtitle: "Фото из папки", icon: "slideshow", sizes: ["small", "medium", "large"], noTheme: true,
            options: [{ key: "folder", label: "Папка", kind: "folder", def: "~/Pictures/Wallparers" }, { key: "interval", label: "Смена, сек", kind: "number", from: 3, to: 120, def: 15 }] },
        { type: "polaroid", category: "photo", title: "Полароид", subtitle: "Фото с подписью", icon: "photo_frame", sizes: ["small", "large"], noTheme: true,
            options: [{ key: "path", label: "Фото", kind: "file", def: "" }, { key: "caption", label: "Подпись", kind: "text", def: "Лето ☀" }, { key: "tilt", label: "Наклон", kind: "number", from: -12, to: 12, def: -3 }] },
        { type: "cpu", category: "system", title: "Процессор", subtitle: "Загрузка и температура", icon: "memory", sizes: ["small", "medium"], options: [] },
        { type: "memory", category: "system", title: "Память", subtitle: "ОЗУ и подкачка", icon: "memory_alt", sizes: ["small", "medium"], options: [] },
        { type: "disk", category: "system", title: "Диск", subtitle: "Свободное место", icon: "hard_drive", sizes: ["small"], options: [] },
        { type: "systemMonitor", category: "system", title: "Монитор системы", subtitle: "ЦП, ОЗУ, диск, сеть", icon: "monitor_heart", sizes: ["medium", "large"], options: [] },
        { type: "network", category: "system", title: "Сеть", subtitle: "Скорость", icon: "network_check", sizes: ["small", "medium"], options: [] },
        { type: "battery", category: "system", title: "Батарея", subtitle: "Заряд", icon: "battery_full", sizes: ["small", "medium"], options: [] },
        { type: "gpu", category: "system", title: "Видеокарта", subtitle: "NVIDIA", icon: "developer_board", sizes: ["small"], options: [] },
        { type: "systemInfo", category: "system", title: "О системе", subtitle: "Ядро, аптайм", icon: "computer", sizes: ["medium"], options: [] },
        { type: "todo", category: "notes", title: "Задачи", subtitle: "Список дел", icon: "checklist", sizes: ["medium", "large"], options: [] },
        { type: "sticky", category: "notes", title: "Стикер", subtitle: "Заметка на столе", icon: "sticky_note_2", sizes: ["small", "medium", "large"], noTheme: true,
            options: [{ key: "color", label: "Цвет", kind: "choice", def: "yellow", choices: [["yellow", "Жёлтый"], ["pink", "Розовый"], ["green", "Зелёный"], ["blue", "Голубой"], ["purple", "Фиолетовый"]] }] },
    ]
    function typeInfo(type) { return instanceTypes.find(t => t.type === type) ?? null; }
    function typeOptions(type) {
        const t = typeInfo(type);
        if (!t) return [];
        return t.noTheme ? t.options : [themeOption].concat(t.options);
    }
    function optsFor(inst) {
        const o = {};
        for (const opt of typeOptions(inst?.type ?? "")) o[opt.key] = opt.def;
        return Object.assign(o, inst?.opts ?? {});
    }
    readonly property var instances: widgetsCfg.instances ?? []
    function instanceById(id) { return instances.find(i => i.id === id) ?? null; }
    function updateInstance(id, changes) {
        const cur = instanceById(id);
        if (cur && !_resizeOk("w_" + id, cur, changes, instanceSizes)) return;
        widgetsCfg.instances = instances.map(i => i.id === id ? Object.assign({}, i, changes) : i);
    }
    function updateInstanceOpts(id, changes) {
        widgetsCfg.instances = instances.map(i => i.id === id ? Object.assign({}, i, { opts: Object.assign({}, i.opts ?? {}, changes) }) : i);
    }
    function deleteInstance(id) {
        widgetsCfg.instances = instances.filter(i => i.id !== id);
        setFavorite("inst:" + id, false);
        stickyIds = stickyIds.filter(s => s !== "inst:" + id);
    }
    function addInstance(type, size, x, y) {
        const id = Date.now().toString(36) + Math.floor(Math.random() * 1000).toString(36);
        const list = instances.slice();
        list.push({ id: id, type: type, size: size, x: Math.round(x), y: Math.round(y), enable: true, opts: {} });
        widgetsCfg.instances = list;
        return id;
    }
    // Ask a desktop instance to open a file/folder picker for one of its options
    signal instancePickRequested(string instId, string key, string kind)

    // w/h: approximate size on the desktop (used to place a dropped widget under the pointer)
    readonly property var catalog: [
        { id: "squareClock", config: "squareClock", category: "clock", title: "Часы", subtitle: "Квадратные", icon: "schedule", w: 170, h: 170 },
        { id: "clock", config: "clock", category: "clock", title: "Часы", subtitle: "Большие", icon: "nest_clock_farsight_analog", w: 260, h: 260 },
        { id: "weatherCard:small", config: "weatherCard", variant: { size: "small" }, category: "weather", title: "Погода", subtitle: "Маленькая", icon: "partly_cloudy_day", w: 170, h: 170 },
        { id: "weatherCard:wide", config: "weatherCard", variant: { size: "wide" }, category: "weather", title: "Погода", subtitle: "Прогноз по часам", icon: "partly_cloudy_day", w: 360, h: 170 },
        { id: "weather", config: "weather", category: "weather", title: "Погода", subtitle: "Круглая", icon: "sunny", w: 200, h: 200 },
        { id: "music", config: "music", category: "music", title: "Музыка", subtitle: "Плеер", icon: "music_note", w: 320, h: 140 },
        { id: "musicWaves", config: "musicWaves", category: "music", title: "Музыка", subtitle: "Волны", icon: "graphic_eq", w: 480, h: 170 },
        { id: "photo:new:small", photo: true, variant: { size: "small" }, category: "photo", title: "Фото", subtitle: "Маленькое", icon: "photo", w: 170, h: 170 },
        { id: "photo:new:wide", photo: true, variant: { size: "wide" }, category: "photo", title: "Фото", subtitle: "Широкое", icon: "photo", w: 360, h: 170 },
        { id: "photo:new:tall", photo: true, variant: { size: "tall" }, category: "photo", title: "Фото", subtitle: "Вертикальное", icon: "photo", w: 250, h: 360 },
        { id: "photo:new:large", photo: true, variant: { size: "large" }, category: "photo", title: "Фото", subtitle: "Большое", icon: "photo", w: 360, h: 360 },
        { id: "obsidianNotes", config: "obsidianNotes", category: "notes", title: "Заметки", subtitle: "Obsidian", icon: "edit_note", w: 340, h: 420 },
        { id: "desktopHub", config: "desktopHub", category: "notes", title: "Хаб", subtitle: "Приложения, задачи, музыка", icon: "dashboard", w: 560, h: 540 },
        { id: "screenTime", config: "screenTime", category: "system", title: "Экранное время", subtitle: "Статистика", icon: "hourglass", w: 340, h: 440 },
    ]

    readonly property var titles: ({
        "clock": "Часы",
        "squareClock": "Квадратные часы",
        "weather": "Погода (круглая)",
        "weatherCard": "Погода",
        "music": "Музыка",
        "musicWaves": "Музыкальные волны",
        "obsidianNotes": "Заметки Obsidian",
        "desktopHub": "Хаб",
        "screenTime": "Экранное время",
        "photo": "Фото",
    })
    function titleFor(widgetId) {
        if (widgetId.startsWith("photo_")) return "Фото";
        if (widgetId.startsWith("w_")) return typeInfo(instanceById(widgetId.substring(2))?.type)?.title ?? "Виджет";
        return titles[widgetId] ?? widgetId;
    }

    readonly property var widgetsCfg: Config.options.background.widgets
    readonly property var photos: widgetsCfg.photos ?? []
    readonly property var favorites: Config.options.background.widgetGallery.favorites ?? []

    function photoById(id) { return photos.find(p => p.id === id) ?? null; }

    // All gallery items (unfiltered), in the user's order
    readonly property var galleryItems: {
        const cfg = root.widgetsCfg;
        const items = [];
        for (const c of root.catalog) {
            if (c.photo) items.push(Object.assign({}, c));
            else if (cfg[c.config] && !cfg[c.config].enable) items.push(Object.assign({}, c));
        }
        for (const t of root.instanceTypes) {
            const sz = root.instanceSizes[t.sizes[0]];
            items.push({ id: "inst:new:" + t.type, inst: true, type: t.type, sizes: t.sizes, variant: { size: t.sizes[0] },
                category: t.category, title: t.title, subtitle: t.subtitle, icon: t.icon, w: sz.w, h: sz.h });
        }
        for (const i of root.instances) {
            if (i.enable) continue;
            const t = root.typeInfo(i.type);
            if (!t) continue;
            const sz = root.instanceSizes[i.size] ?? root.instanceSizes.small;
            items.push({ id: "inst:" + i.id, instId: i.id, type: i.type, variant: { size: i.size },
                category: t.category, title: t.title, subtitle: "Убран со стола", icon: t.icon, w: sz.w, h: sz.h });
        }
        for (const p of root.photos) {
            if (p.enable) continue;
            const s = root.photoSizes[p.size] ?? root.photoSizes.small;
            const name = (p.path || "").split("/").pop();
            items.push({ id: "photo:" + p.id, photoId: p.id, path: p.path || "", category: "photo",
                title: "Фото", subtitle: name || s.label, icon: "photo", variant: { size: p.size }, w: s.w, h: s.h });
        }
        const order = Config.options.background.widgetGallery.order ?? [];
        const rank = id => {
            const i = order.indexOf(id);
            if (i >= 0) return i;
            let ci = root.catalog.findIndex(c => c.id === id);
            if (ci < 0 && id.startsWith("inst:new:")) ci = 100 + root.instanceTypes.findIndex(t => "inst:new:" + t.type === id);
            return 10000 + (ci >= 0 ? ci : 500);
        };
        items.sort((a, b) => rank(a.id) - rank(b.id));
        return items;
    }

    function matchesFilter(item, f) {
        if (f === "all") return true;
        if (f === "favorites") return favorites.indexOf(item.id) !== -1;
        return item.category === f;
    }
    readonly property var visibleItems: galleryItems.filter(i => matchesFilter(i, root.filter) || root.stickyIds.indexOf(i.id) !== -1)

    function countFor(f) { return galleryItems.filter(i => matchesFilter(i, f)).length; }

    // ───────────── favorites ─────────────
    function isFavorite(id) { return favorites.indexOf(id) !== -1; }
    function setFavorite(id, on) {
        const f = favorites.filter(x => x !== id);
        if (on) f.push(id);
        Config.options.background.widgetGallery.favorites = f;
    }
    function toggleFavorite(id) { setFavorite(id, !isFavorite(id)); }

    // Gallery ids a desktop widget turns into when it goes back to the gallery
    function galleryIdsFor(widgetId) {
        if (widgetId.startsWith("photo_")) return ["photo:" + widgetId.substring(6)];
        if (widgetId.startsWith("w_")) return ["inst:" + widgetId.substring(2)];
        return catalog.filter(c => c.config === widgetId).map(c => c.id);
    }
    // The gallery id that matches the desktop widget's current look (for favourites)
    function primaryGalleryId(widgetId) {
        if (widgetId.startsWith("photo_")) return "photo:" + widgetId.substring(6);
        if (widgetId.startsWith("w_")) return "inst:" + widgetId.substring(2);
        const ids = catalog.filter(c => c.config === widgetId);
        const cfg = widgetsCfg[widgetId];
        const match = ids.find(c => !c.variant || Object.keys(c.variant).every(k => cfg?.[k] === c.variant[k]));
        return (match ?? ids[0])?.id ?? widgetId;
    }

    // ───────────── ordering ─────────────
    function moveInOrder(ids, beforeId) {
        let order = (Config.options.background.widgetGallery.order ?? []).slice();
        // make sure every known id is in the list so positions are stable
        for (const it of galleryItems) if (order.indexOf(it.id) === -1) order.push(it.id);
        order = order.filter(x => ids.indexOf(x) === -1);
        let at = beforeId ? order.indexOf(beforeId) : -1;
        if (at < 0) at = order.length;
        order.splice(at, 0, ...ids);
        Config.options.background.widgetGallery.order = order;
    }

    // ───────────── desktop <-> gallery ─────────────
    // Put a gallery item on the desktop with its top-left corner at (x, y) (canvas coords)
    function place(item, x, y) {
        x = Math.max(0, Math.round(x));
        y = Math.max(0, Math.round(y));
        // No room on the desktop -> nothing is added until something is removed
        const name = item.instId ? "w_" + item.instId : item.photoId ? "photo_" + item.photoId : (item.config ?? "");
        const spot = DesktopShortcuts.findWidgetSpot(name, item.w ?? 170, item.h ?? 170, x, y);
        if (!spot) { DesktopShortcuts.warnNoSpace("виджет"); return ""; }
        x = spot.x;
        y = spot.y;
        stickyIds = stickyIds.filter(s => s !== item.id);
        if (item.inst) return "w_" + addInstance(item.type, item.variant?.size ?? "small", x, y);
        if (item.instId) {
            updateInstance(item.instId, { enable: true, x: x, y: y, size: item.variant?.size ?? instanceById(item.instId)?.size });
            return "w_" + item.instId;
        }
        if (item.photo) {
            const id = Date.now().toString(36) + Math.floor(Math.random() * 1000).toString(36);
            const list = photos.slice();
            list.push({ id: id, path: "", x: x, y: y, size: item.variant?.size ?? "small", radius: 24, enable: true, fit: "crop" });
            widgetsCfg.photos = list;
            return "photo_" + id;
        }
        if (item.photoId) {
            updatePhoto(item.photoId, { enable: true, x: x, y: y });
            return "photo_" + item.photoId;
        }
        const cfg = widgetsCfg[item.config];
        if (!cfg) return "";
        if (item.variant) for (const k of Object.keys(item.variant)) cfg[k] = item.variant[k];
        if (cfg.placementStrategy !== undefined) cfg.placementStrategy = "free";
        cfg.x = x;
        cfg.y = y;
        cfg.enable = true;
        return item.config;
    }

    // Take a widget off the desktop. beforeId: gallery item it is dropped in front of.
    function remove(widgetId, beforeId) {
        const ids = galleryIdsFor(widgetId);
        if (widgetId.startsWith("photo_")) {
            updatePhoto(widgetId.substring(6), { enable: false });
        } else if (widgetId.startsWith("w_")) {
            updateInstance(widgetId.substring(2), { enable: false });
        } else {
            const cfg = widgetsCfg[widgetId];
            if (cfg) cfg.enable = false;
        }
        if (editMode) {
            const s = stickyIds.filter(x => ids.indexOf(x) === -1);
            stickyIds = s.concat(ids);
            if (beforeId !== undefined) moveInOrder(ids, beforeId);
        }
    }

    function isOnDesktop(widgetId) {
        if (widgetId.startsWith("photo_")) return !!photoById(widgetId.substring(6))?.enable;
        if (widgetId.startsWith("w_")) return !!instanceById(widgetId.substring(2))?.enable;
        return !!widgetsCfg[widgetId]?.enable;
    }

    // ───────────── workspaces ─────────────
    // Every widget (config widget, photo frame, instance) may be limited to some workspaces:
    // allWorkspaces (bool, default true) + workspaces ("1,3,5").
    function _wsEntry(widgetId) {
        if (widgetId.startsWith("photo_")) return photoById(widgetId.substring(6));
        if (widgetId.startsWith("w_")) return instanceById(widgetId.substring(2));
        return widgetsCfg[widgetId] ?? null;
    }
    function parseWorkspaces(str) {
        return String(str ?? "").split(",").map(s => parseInt(s.trim())).filter(n => !isNaN(n));
    }
    function showsOnAllWorkspaces(widgetId) {
        const e = _wsEntry(widgetId);
        return !e || e.allWorkspaces === undefined || !!e.allWorkspaces;
    }
    function workspacesOf(widgetId) {
        const e = _wsEntry(widgetId);
        return e && e.workspaces !== undefined ? parseWorkspaces(e.workspaces) : [1, 2, 3, 4, 5, 6, 7, 8, 9, 10];
    }
    function setWorkspaces(widgetId, all, list) {
        const changes = { allWorkspaces: all };
        if (list !== undefined) changes.workspaces = list.slice().sort((a, b) => a - b).join(",");
        if (widgetId.startsWith("photo_")) {
            const id = widgetId.substring(6);
            widgetsCfg.photos = photos.map(p => p.id === id ? Object.assign({}, p, changes) : p);
        } else if (widgetId.startsWith("w_")) {
            updateInstance(widgetId.substring(2), changes);
        } else {
            const cfg = widgetsCfg[widgetId];
            if (!cfg) return;
            cfg.allWorkspaces = changes.allWorkspaces;
            if (changes.workspaces !== undefined) cfg.workspaces = changes.workspaces;
        }
    }
    function toggleAllWorkspaces(widgetId) {
        const all = showsOnAllWorkspaces(widgetId);
        // Leaving "all": start from the saved list (all ten if it was empty)
        let list = workspacesOf(widgetId);
        if (all && list.length === 0) list = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10];
        setWorkspaces(widgetId, !all, list);
    }
    function toggleWorkspace(widgetId, ws) {
        const list = showsOnAllWorkspaces(widgetId) ? [] : workspacesOf(widgetId);
        const i = list.indexOf(ws);
        if (i !== -1) list.splice(i, 1); else list.push(ws);
        // Nothing picked = back to every workspace, so the widget can't vanish for good
        if (list.length === 0) setWorkspaces(widgetId, true);
        else setWorkspaces(widgetId, false, list);
    }

    // ───────────── photos ─────────────
    function updatePhoto(id, changes) {
        const cur = photoById(id);
        if (cur && !_resizeOk("photo_" + id, cur, changes, photoSizes)) return;
        widgetsCfg.photos = photos.map(p => p.id === id ? Object.assign({}, p, changes) : p);
    }
    // A widget on the desktop that grows needs room: keep its spot if it still fits,
    // otherwise move it to the nearest free spot; with no room the change is refused.
    // Adds x/y to `changes` when it has to move. Returns false when refused.
    function _resizeOk(name, cur, changes, sizes) {
        if (changes.size === undefined || changes.size === cur.size || changes.x !== undefined) return true;
        if (!cur.enable || changes.enable === false) return true;
        const d = sizes[changes.size];
        if (!d) return true;
        const rect = DesktopShortcuts.widgetRects[name] ?? { x: cur.x ?? 0, y: cur.y ?? 0 };
        const spot = DesktopShortcuts.findWidgetSpot(name, d.w, d.h, rect.x, rect.y);
        if (!spot) { DesktopShortcuts.warnNoSpace("виджет такого размера"); return false; }
        if (spot.x !== rect.x || spot.y !== rect.y) { changes.x = spot.x; changes.y = spot.y; }
        return true;
    }
    /** Resize a single-config widget (weatherCard) with the same room check. */
    function setConfigSize(name, size, w, h) {
        const cfg = widgetsCfg[name];
        if (!cfg || cfg.size === size) return;
        if (cfg.enable) {
            const rect = DesktopShortcuts.widgetRects[name] ?? { x: cfg.x ?? 0, y: cfg.y ?? 0 };
            const spot = DesktopShortcuts.findWidgetSpot(name, w, h, rect.x, rect.y);
            if (!spot) { DesktopShortcuts.warnNoSpace("виджет такого размера"); return; }
            if (spot.x !== rect.x || spot.y !== rect.y) {
                if (cfg.placementStrategy !== undefined) cfg.placementStrategy = "free";
                cfg.x = spot.x; cfg.y = spot.y;
            }
        }
        cfg.size = size;
    }
    function deletePhoto(id) {
        widgetsCfg.photos = photos.filter(p => p.id !== id);
        setFavorite("photo:" + id, false);
        stickyIds = stickyIds.filter(s => s !== "photo:" + id);
    }
    // Generic position commit for any desktop widget id
    // ───────── alignment guides while dragging ─────────
    // { name, x, y, w, h, lines: [{ x1, y1, x2, y2 }] } in desktop (canvas) coordinates, or null
    property var dragGuide: null
    readonly property int snapDistance: 6
    /** Snap a dragged w×h widget at (x,y) to edges/centres of the other widgets (within a few px)
     *  and return the snapped position plus the guide lines that match exactly. */
    function computeGuides(name, x, y, w, h) {
        const others = DesktopShortcuts._otherRects(name);
        const xs = r => [r.x, r.x + r.w / 2, r.x + r.w];
        const ys = r => [r.y, r.y + r.h / 2, r.y + r.h];
        let bestDX = snapDistance + 1, bestDY = snapDistance + 1;
        for (const o of others) {
            for (const a of xs({ x: x, w: w })) for (const b of xs(o)) if (Math.abs(b - a) < Math.abs(bestDX)) bestDX = b - a;
            for (const a of ys({ y: y, h: h })) for (const b of ys(o)) if (Math.abs(b - a) < Math.abs(bestDY)) bestDY = b - a;
        }
        if (Math.abs(bestDX) <= snapDistance) x += bestDX;
        if (Math.abs(bestDY) <= snapDistance) y += bestDY;
        x = Math.round(x); y = Math.round(y);
        const me = { x: x, y: y, w: w, h: h };
        const lines = [];
        const seen = {};
        const add = (l) => {
            const key = [l.x1, l.y1, l.x2, l.y2].map(Math.round).join(",");
            if (!seen[key]) { seen[key] = true; lines.push(l); }
        };
        for (const o of others) {
            const top = Math.min(me.y, o.y), bottom = Math.max(me.y + me.h, o.y + o.h);
            const left = Math.min(me.x, o.x), right = Math.max(me.x + me.w, o.x + o.w);
            for (const a of xs(me)) for (const b of xs(o)) if (Math.abs(a - b) < 0.5) add({ x1: a, y1: top, x2: a, y2: bottom });
            for (const a of ys(me)) for (const b of ys(o)) if (Math.abs(a - b) < 0.5) add({ x1: left, y1: a, x2: right, y2: a });
        }
        return { x: x, y: y, lines: lines };
    }
    function setDragGuide(name, x, y, w, h, lines) {
        // keep the same lines array while it doesn't change, so the overlay's
        // Repeater doesn't rebuild its line items on every mouse move
        const old = dragGuide;
        if (old && JSON.stringify(old.lines) === JSON.stringify(lines)) lines = old.lines;
        if (old && old.name === name && old.x === x && old.y === y && old.w === w && old.h === h && old.lines === lines) return;
        dragGuide = { name: name, x: x, y: y, w: w, h: h, lines: lines };
    }
    function clearDragGuide() { dragGuide = null; }

    // Returns the position actually used ({x,y}), or null when it was refused (widget goes back).
    function commitPosition(widgetId, x, y) {
        const rect = DesktopShortcuts.widgetRects[widgetId];
        if (rect) {
            const spot = DesktopShortcuts.findWidgetSpot(widgetId, rect.w, rect.h, x, y);
            if (!spot) { DesktopShortcuts.warnNoSpace("виджет сюда"); return null; }
            x = spot.x; y = spot.y;
        }
        _commit(widgetId, x, y);
        return { x: x, y: y };
    }
    function _commit(widgetId, x, y) {
        if (widgetId.startsWith("w_")) {
            updateInstance(widgetId.substring(2), { x: Math.round(x), y: Math.round(y) });
            return;
        }
        if (widgetId.startsWith("photo_")) {
            updatePhoto(widgetId.substring(6), { x: Math.round(x), y: Math.round(y) });
            return;
        }
        const cfg = widgetsCfg[widgetId];
        if (!cfg) return;
        if (cfg.placementStrategy !== undefined) cfg.placementStrategy = "free";
        cfg.x = x;
        cfg.y = y;
    }

    // qs -c ii ipc call widgets edit | done | toggle
    IpcHandler {
        target: "widgets"
        function edit(): void { root.enterEdit(Hyprland.focusedMonitor?.name ?? ""); }
        function done(): void { root.exitEdit(); }
        function toggle(): void { root.toggleEdit(Hyprland.focusedMonitor?.name ?? ""); }
    }

    // ───────────── manager window ─────────────
    function openManager(page) {
        Quickshell.execDetached(["bash", "-c", "~/.config/quickshell/open-widget-manager.sh \"$1\"", "_", page || ""]);
    }
}
