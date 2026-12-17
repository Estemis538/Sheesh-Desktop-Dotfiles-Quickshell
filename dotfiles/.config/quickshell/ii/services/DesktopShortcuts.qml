pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import Quickshell
import Quickshell.Io
import QtQuick
import Qt.labs.folderlistmodel

/**
 * Desktop icons ("ярлыки") — single source of truth.
 *
 * Item kinds:
 *   app     — target = .desktop entry id (launched through DesktopEntries)
 *   command — target = shell command
 *   folder  — target = directory path   (xdg-open)
 *   file    — target = file path        (xdg-open)
 *   url     — target = URL              (xdg-open)
 *   trash   — the recycle bin (one per desktop). Files dropped on it go to the system
 *             trash; shortcuts dropped on it are just removed from the desktop.
 *   group   — app folder (like on a phone). Items inside it have inGroup = group id
 *             and keep their order in `row`; they don't take desktop cells.
 *
 * Positions are grid cells (col,row) inside the work area of the desktop screen,
 * so they don't depend on pixel size. ALL geometry (cell size, icon size, font)
 * comes from `metrics` here — the view never hardcodes sizes.
 *
 * File: ~/.local/state/quickshell/user/desktop_shortcuts.json
 *   { version: 3, iconSize, showShortcuts, singleClick, screen,
 *     shortcuts: [{ id, kind, name, icon, target, col, row }] }
 * Version-1 files ({gridSize, isFolder, command}) are migrated on load.
 */
Singleton {
    id: root

    // ---------- settings ----------
    // 0 = medium, 1 = large, 2 = huge
    property int iconSize: 0
    property bool showShortcuts: true
    property bool singleClick: false
    property bool showTrash: true
    // Recycle bin look: "popcat" (closed cat, opens its mouth when something is dragged over it) | "classic"
    property string trashStyle: "popcat"
    readonly property string popcatClosed: Quickshell.shellPath("assets/images/trash/popcat-closed.png")
    readonly property string popcatOpen: Quickshell.shellPath("assets/images/trash/popcat-open.png")
    // Shortcut templates shown in the "create shortcut" window (one click adds them)
    readonly property var templates: [
        { id: "trash-popcat", kind: "trash", style: "popcat", title: "Корзина Pop Cat", subtitle: "Открывает рот, когда к ней подносят файл", icon: popcatClosed, iconHover: popcatOpen },
        { id: "trash-classic", kind: "trash", style: "classic", title: "Корзина", subtitle: "Обычная иконка корзины", icon: "", iconHover: "" },
    ]
    /** Put the recycle bin on the desktop with the given look (there is only ever one). */
    function addTemplate(t) {
        if (t.kind === "trash") {
            trashStyle = t.style;
            showTrash = true;
            if (hasLayer) _ensureTrash();
            save();
        }
    }
    // Corner badges on shortcuts (arrow / globe / link).
    property bool showBadges: true
    // Output name the icons live on; "" = first screen.
    property string screen: ""
    property bool loaded: false

    readonly property var sizePresets: [
        { label: "Средние", icon: 48, font: 12, cellW: 96,  cellH: 102 },
        { label: "Крупные", icon: 64, font: 13, cellW: 112, cellH: 122 },
        { label: "Огромные", icon: 96, font: 14, cellW: 144, cellH: 158 }
    ]
    readonly property var metrics: sizePresets[Math.max(0, Math.min(sizePresets.length - 1, iconSize))]
    readonly property int cellW: metrics.cellW
    readonly property int cellH: metrics.cellH
    readonly property int margin: 8

    // Grid size of the visible work area; set by the active DesktopIconLayer.
    property int gridCols: 16
    property int gridRows: 8
    // True in the shell process that shows the icons (false in the editor window).
    property bool hasLayer: false
    // Top-left of cell (0,0) in screen pixels; set by the active DesktopIconLayer.
    property int gridOriginX: margin
    property int gridOriginY: margin
    onGridColsChanged: fitTimer.restart()
    onGridRowsChanged: fitTimer.restart()

    // ---------- desktop widgets as grid obstacles ----------
    // Each desktop widget (notes, clock, weather, ...) reports its pixel rect here.
    // A widget keeps its pixel size; the cells it covers are derived from the current
    // icon size, so smaller icons = more (smaller) cells under the same widget.
    // Rects are remembered (and saved), so a widget that is only shown on some
    // workspaces still reserves its place and icons don't jump around.
    property var widgetRects: ({})   // name -> { x, y, w, h }

    function reportWidgetRect(name, x, y, w, h) {
        if (!name || w <= 0 || h <= 0) return;
        const r = { x: Math.round(x), y: Math.round(y), w: Math.round(w), h: Math.round(h) };
        const old = widgetRects[name];
        if (old && old.x === r.x && old.y === r.y && old.w === r.w && old.h === r.h) return;
        const n = Object.assign({}, widgetRects);
        n[name] = r;
        widgetRects = n;
        save();
    }

    // Which reported widgets are enabled, worked out once per config change.
    // (Reading Config from JS is slow: the spot search used to do it thousands of times per drag.)
    readonly property var _blocksMap: {
        const out = {};
        const w = Config.options?.background?.widgets;
        if (!w) return out;
        for (const i of (w.instances ?? [])) if (i.enable) out["w_" + i.id] = true;
        for (const p of (w.photos ?? [])) if (p.enable) out["photo_" + p.id] = true;
        for (const k of Object.keys(widgetRects)) {
            if (k.startsWith("w_") || k.startsWith("photo_")) continue;
            const c = w[k];
            if (c && c.enable && !(k === "clock" && c.showOnlyWhenLocked)) out[k] = true;
        }
        return out;
    }
    function widgetBlocks(name) { return _blocksMap[name] === true; }
    /** Rects of the enabled widgets other than `name` */
    function _otherRects(name) {
        const out = [];
        const map = _blocksMap;
        for (const k of Object.keys(widgetRects)) if (k !== name && map[k]) out.push(widgetRects[k]);
        return out;
    }

    // Set of "c,r" cells covered by enabled widgets. A cell counts as covered when
    // the widget overlaps at least 20% of it in both directions.
    readonly property var blockedCells: {
        const set = {};
        const rects = widgetRects;
        for (const name of Object.keys(rects)) {
            if (!widgetBlocks(name)) continue;
            const r = rects[name];
            const c0 = Math.floor((r.x - gridOriginX + cellW * 0.2) / cellW);
            const c1 = Math.floor((r.x + r.w - gridOriginX - cellW * 0.2) / cellW);
            const r0 = Math.floor((r.y - gridOriginY + cellH * 0.2) / cellH);
            const r1 = Math.floor((r.y + r.h - gridOriginY - cellH * 0.2) / cellH);
            for (let c = Math.max(0, c0); c <= Math.min(gridCols - 1, c1); c++)
                for (let rr = Math.max(0, r0); rr <= Math.min(gridRows - 1, r1); rr++)
                    set[c + "," + rr] = true;
        }
        return set;
    }
    onBlockedCellsChanged: fitTimer.restart()

    function isBlocked(col, row) { return blockedCells[col + "," + row] === true; }

    // ---------- desktop space limit ----------
    // Nothing may be put on the desktop when there is no room left for it:
    // widgets can't overlap each other and must always leave enough cells for all icons;
    // a new icon needs a free cell. Otherwise the user is told to remove something first.
    signal noSpace(string what)
    property real _lastWarn: 0
    function warnNoSpace(what) {
        noSpace(what);
        const now = Date.now();
        if (now - _lastWarn < 1500) return;
        _lastWarn = now;
        Quickshell.execDetached(["notify-send", "-a", "Рабочий стол", "-i", "dialog-warning",
            "Нет места на рабочем столе", "Чтобы добавить " + what + ", сначала уберите что-нибудь со стола."]);
    }
    function _rectCells(r, set) {
        const c0 = Math.floor((r.x - gridOriginX + cellW * 0.2) / cellW);
        const c1 = Math.floor((r.x + r.w - gridOriginX - cellW * 0.2) / cellW);
        const r0 = Math.floor((r.y - gridOriginY + cellH * 0.2) / cellH);
        const r1 = Math.floor((r.y + r.h - gridOriginY - cellH * 0.2) / cellH);
        for (let c = Math.max(0, c0); c <= Math.min(gridCols - 1, c1); c++)
            for (let rr = Math.max(0, r0); rr <= Math.min(gridRows - 1, r1); rr++)
                set[c + "," + rr] = true;
    }
    function desktopIconCount() {
        let n = 0;
        for (let i = 0; i < lm.count; i++) if (lm.get(i).inGroup === "") n++;
        return n;
    }
    function _hasFreeCell(taken) {
        for (let c = 0; c < gridCols; c++)
            for (let r = 0; r < gridRows; r++)
                if (!taken[_key(c, r)]) return true;
        return false;
    }
    function freeCellCount(taken) {
        let n = 0;
        for (let c = 0; c < gridCols; c++)
            for (let r = 0; r < gridRows; r++)
                if (!taken[_key(c, r)]) n++;
        return n;
    }
    // Area widgets may occupy: the visible desktop work area (not under the bar/dock).
    readonly property var workArea: ({
        x: 0, y: 0,
        w: gridOriginX * 2 + gridCols * cellW,
        h: gridOriginY + gridRows * cellH + margin
    })
    readonly property int widgetGap: 8
    /** Would widget `name` at rect r hit another widget? */
    function widgetCollides(name, r) {
        const g = widgetGap;
        for (const k of Object.keys(widgetRects)) {
            if (k === name || !widgetBlocks(k)) continue;
            const o = widgetRects[k];
            if (r.x < o.x + o.w + g && r.x + r.w + g > o.x && r.y < o.y + o.h + g && r.y + r.h + g > o.y) return true;
        }
        return false;
    }
    /** Would all icons still have a cell if widget `name` had rect r? */
    function iconsFitWith(name, r) {
        if (!hasLayer) return true;
        const set = {};
        for (const k of Object.keys(widgetRects))
            if (k !== name && widgetBlocks(k)) _rectCells(widgetRects[k], set);
        _rectCells(r, set);
        return freeCellCount(set) >= desktopIconCount();
    }
    function widgetSpotOk(name, r) {
        const a = workArea;
        if (r.x < a.x || r.y < a.y || r.x + r.w > Math.max(a.x + a.w, r.w) || r.y + r.h > Math.max(a.y + a.h, r.h)) return false;
        return !widgetCollides(name, r) && iconsFitWith(name, r);
    }
    /** Free spot for a w×h widget closest to (px,py), or null when the desktop is full. */
    function findWidgetSpot(name, w, h, px, py) {
        const a = workArea;
        w = Math.round(w); h = Math.round(h);
        const want = { x: Math.round(px), y: Math.round(py), w: w, h: h };
        if (widgetSpotOk(name, want)) return { x: want.x, y: want.y };
        const maxX = a.x + a.w - w, maxY = a.y + a.h - h;
        if (maxX < a.x || maxY < a.y) return null;
        // everything that doesn't depend on the candidate is computed once
        const others = _otherRects(name);
        const gp = widgetGap;
        const hits = (x, y) => {
            for (const o of others)
                if (x < o.x + o.w + gp && x + w + gp > o.x && y < o.y + o.h + gp && y + h + gp > o.y) return true;
            return false;
        };
        const base = {};
        for (const o of others) _rectCells(o, base);
        const need = desktopIconCount();
        const fits = (x, y) => {
            if (!hasLayer) return true;
            const set = Object.assign({}, base);
            _rectCells({ x: x, y: y, w: w, h: h }, set);
            return freeCellCount(set) >= need;
        };
        const step = 16;
        const cand = [];
        for (let y = a.y; y <= maxY; y += step)
            for (let x = a.x; x <= maxX; x += step)
                if (!hits(x, y)) cand.push({ x: x, y: y, d: (x - px) * (x - px) + (y - py) * (y - py) });
        // also try the clamped wanted spot itself
        cand.push({ x: Math.max(a.x, Math.min(maxX, want.x)), y: Math.max(a.y, Math.min(maxY, want.y)), d: -1 });
        cand.sort((p, q) => p.d - q.d);
        for (const c of cand)
            if (!hits(c.x, c.y) && fits(c.x, c.y)) return { x: c.x, y: c.y };
        return null;
    }

    readonly property alias model: lm
    readonly property int count: lm.count
    readonly property var kinds: ["app", "command", "folder", "file", "url", "group", "trash"]
    // Bumped on every change, so bindings that read group contents re-evaluate.
    property int revision: 0

    ListModel { id: lm }

    property string _lastWritten: ""

    // ---------- lookup ----------
    function indexOfId(sid) {
        for (let i = 0; i < lm.count; i++)
            if (lm.get(i).sid === sid) return i;
        return -1;
    }

    function find(sid) {
        const i = indexOfId(sid);
        return i < 0 ? null : lm.get(i);
    }

    function indexAtCell(col, row) {
        for (let i = 0; i < lm.count; i++) {
            const it = lm.get(i);
            if (it.inGroup === "" && it.col === col && it.row === row) return i;
        }
        return -1;
    }

    function isScreenActive(screenName) {
        if (root.screen !== "" && Quickshell.screens.some(s => s.name === root.screen))
            return screenName === root.screen;
        return Quickshell.screens.length > 0 && Quickshell.screens[0].name === screenName;
    }

    // ---------- recycle bin ----------
    // Watches the freedesktop trash folder so the icon switches between empty/full.
    readonly property int trashCount: trashFolder.count
    FolderListModel {
        id: trashFolder
        folder: "file://" + Quickshell.env("HOME") + "/.local/share/Trash/files"
        showHidden: true
        showDirs: true
        showDotAndDotDot: false
    }

    function trashId() {
        for (let i = 0; i < lm.count; i++) if (lm.get(i).kind === "trash") return lm.get(i).sid;
        return "";
    }

    /** Make sure exactly one recycle bin exists when it should be shown (only the icon shell does it). */
    function _ensureTrash() {
        const id = trashId();
        if (showTrash && id === "") {
            if (hasLayer && !_hasFreeCell(_occupied())) {
                showTrash = false;
                warnNoSpace("корзину");
                return true;
            }
            const p = _nearestFree(0, 0, _occupied());
            lm.append({ sid: "trash", kind: "trash", name: "Корзина", icon: "", target: "trash:/", col: p.col, row: p.row, inGroup: "" });
            return true;
        }
        if (!showTrash && id !== "") {
            lm.remove(indexOfId(id));
            return true;
        }
        return false;
    }

    // ---------- protected places (never go to the trash from the desktop) ----------
    readonly property string homeDir: Quickshell.env("HOME")
    // Standard home folders (English and Russian names)
    readonly property var protectedHomeDirs: ["Desktop", "Downloads", "Documents", "Pictures", "Music", "Videos", "Templates", "Public",
        "Рабочий стол", "Загрузки", "Документы", "Изображения", "Музыка", "Видео", "Шаблоны", "Общедоступные"]
    function _cleanPath(p) {
        p = String(p || "");
        if (p.startsWith("file://")) p = decodeURIComponent(p.substring(7));
        if (p === "~" || p.startsWith("~/")) p = homeDir + p.substring(1);
        p = p.replace(/\/+/g, "/");
        while (p.length > 1 && p.endsWith("/")) p = p.slice(0, -1);
        return p;
    }
    /** True for anything that must not be thrown away by accident:
     *  everything outside the home folder (system), the home folder itself,
     *  its standard folders (Desktop, Downloads, ...) and hidden folders (.config, ...). */
    function isProtectedPath(path) {
        const p = _cleanPath(path);
        if (!p.startsWith("/") || /(^|\/)\.\.?(\/|$)/.test(p)) return true;
        if (!p.startsWith(homeDir + "/")) return true;
        const rel = p.substring(homeDir.length + 1);
        const top = rel.split("/")[0];
        if (top.startsWith(".")) return true;
        if (rel === top && protectedHomeDirs.includes(top)) return true;
        return false;
    }
    function _shortName(p) {
        p = _cleanPath(p);
        return p === homeDir ? "~" : (p.split("/").pop() || p);
    }
    function _warnProtected(names, what) {
        Quickshell.execDetached(["notify-send", "-a", "Рабочий стол", "-i", "dialog-warning",
            "Нельзя в корзину", names.join(", ") + ": " + what]);
    }

    /** Move local files to the system trash (same trash Dolphin shows; restorable there).
     *  Protected places are skipped with a notification. */
    function trashFiles(paths) {
        const ok = [], blocked = [];
        for (const p of paths) (isProtectedPath(p) ? blocked : ok).push(_cleanPath(p));
        if (blocked.length) _warnProtected(blocked.map(_shortName), "системные и важные папки не удаляются с рабочего стола.");
        if (!ok.length) return;
        Quickshell.execDetached(["kioclient", "move"].concat(ok).concat(["trash:/"]));
    }
    /** Shortcut ids that may be thrown into the recycle bin (shortcuts of protected folders stay). */
    function trashableShortcuts(ids) {
        const keep = [];
        const res = ids.filter(sid => {
            const it = find(sid);
            if (it && it.kind === "folder" && isProtectedPath(it.target)) { keep.push(it.name || _shortName(it.target)); return false; }
            return true;
        });
        if (keep.length) _warnProtected(keep, "ярлыки важных папок не выбрасываются в корзину. Убрать ярлык: ПКМ → удалить.");
        return res;
    }

    function emptyTrash() {
        Quickshell.execDetached(["ktrash6", "--empty"]);
    }

    function setShowBadges(v) {
        showBadges = v;
        save();
    }

    function setShowTrash(v) {
        showTrash = v;
        if (hasLayer) _ensureTrash();
        save();
    }

    // ---------- styling helpers ----------
    /** Base color with its HSL saturation/lightness scaled by the given multipliers. */
    function styledColor(hex, satMul, lightMul) {
        const c = Qt.color(hex || "#ffffff");
        return Qt.hsla(Math.max(0, c.hslHue),
            Math.max(0, Math.min(1, c.hslSaturation * (satMul ?? 1))),
            Math.max(0, Math.min(1, c.hslLightness * (lightMul ?? 1))), 1);
    }

    // ---------- icons ----------
    function _desktopEntry(id) {
        if (!id) return null;
        return DesktopEntries.byId(id) ?? DesktopEntries.heuristicLookup(id);
    }

    function fallbackSymbol(kind) {
        switch (kind) {
        case "folder": return "folder";
        case "file": return "description";
        case "url": return "public";
        case "app": return "apps";
        case "group": return "folder_special";
        case "trash": return "delete";
        case "template": return "auto_awesome";
        default: return "terminal";
        }
    }

    /** Image URL for an icon spec, or "" when it should be drawn as a Material symbol. */
    function iconUrl(icon, kind, target) {
        let spec = icon || "";
        // Cool-Dark style tile; fullness is shown by a count badge on the desktop icon.
        if (spec === "" && kind === "trash" && trashStyle === "popcat") spec = popcatClosed;
        if (spec === "" && kind === "trash") spec = Quickshell.iconPath("folder-trash", true) ? "folder-trash" : (trashCount > 0 ? "user-trash-full" : "user-trash");
        if (spec === "" && kind === "app") spec = _desktopEntry(target)?.icon ?? "";
        if (spec === "" && kind === "folder") spec = "folder";
        if (spec === "") return "";
        if (spec.startsWith("/")) return "file://" + spec;
        if (/^[a-z]+:\/\//.test(spec)) return spec;
        if (spec.startsWith("symbol:")) return "";
        // Freedesktop icon theme name (firefox, org.telegram.desktop, folder, ...)
        return Quickshell.iconPath(spec, true) || "";
    }

    /** Material symbol used when iconUrl() is empty. */
    function iconSymbol(icon, kind) {
        if (icon && icon.startsWith("symbol:")) return icon.substring(7);
        // Old format stored bare symbol names like "terminal" / "folder".
        if (icon && /^[a-z_]+$/.test(icon) && Quickshell.iconPath(icon, true) === "") return icon;
        return fallbackSymbol(kind);
    }

    // ---------- placement ----------
    function _key(c, r) { return c + "," + r; }

    function _occupied(exceptIds) {
        const skip = exceptIds || {};
        const set = Object.assign({}, blockedCells);
        for (let i = 0; i < lm.count; i++) {
            const it = lm.get(i);
            if (it.inGroup !== "" || it.col < 0 || skip[it.sid]) continue;
            set[_key(it.col, it.row)] = true;
        }
        return set;
    }

    function _inGrid(c, r) {
        return c >= 0 && r >= 0 && c < Math.max(1, gridCols) && r < Math.max(1, gridRows);
    }

    // Nearest free in-grid cell to (col,row). `taken` is a set of "c,r".
    function _nearestFree(col, row, taken) {
        const cols = Math.max(1, gridCols), rows = Math.max(1, gridRows);
        col = Math.max(0, Math.min(cols - 1, col));
        row = Math.max(0, Math.min(rows - 1, row));
        if (!taken[_key(col, row)]) return { col: col, row: row };
        const maxD = Math.max(cols, rows);
        for (let d = 1; d <= maxD; d++) {
            let best = null, bestDist = 1e9;
            for (let dc = -d; dc <= d; dc++) {
                for (let dr = -d; dr <= d; dr++) {
                    if (Math.max(Math.abs(dc), Math.abs(dr)) !== d) continue;
                    const c = col + dc, r = row + dr;
                    if (!_inGrid(c, r) || taken[_key(c, r)]) continue;
                    const dist = dc * dc + dr * dr;
                    if (dist < bestDist) { bestDist = dist; best = { col: c, row: r }; }
                }
            }
            if (best) return best;
        }
        return _firstFree(taken);
    }

    // First free cell filling columns top→bottom, left→right (Windows order).
    function _firstFree(taken) {
        const rows = Math.max(1, gridRows);
        for (let c = 0; c < 500; c++)
            for (let r = 0; r < rows; r++)
                if (!taken[_key(c, r)]) return { col: c, row: r };
        return { col: 0, row: 0 };
    }

    /** Move items that are unplaced, overlapping or outside the visible grid. */
    function fitToGrid() {
        if (!loaded || !hasLayer) return; // only the shell that shows the icons rearranges them
        let changed = _ensureTrash();
        const taken = Object.assign({}, blockedCells);
        const pending = [];
        for (let i = 0; i < lm.count; i++) {
            const it = lm.get(i);
            if (it.inGroup !== "") continue; // lives inside an app folder
            const k = _key(it.col, it.row);
            if (it.col < 0 || !_inGrid(it.col, it.row) || taken[k]) pending.push(i);
            else taken[k] = true;
        }
        const dropped = [];
        for (const i of pending) {
            const it = lm.get(i);
            if (it.col < 0 && it.kind !== "trash" && !_hasFreeCell(taken)) { dropped.push(it.sid); continue; }
            const p = it.col < 0 ? _firstFree(taken) : _nearestFree(it.col, it.row, taken);
            taken[_key(p.col, p.row)] = true;
            lm.setProperty(i, "col", p.col);
            lm.setProperty(i, "row", p.row);
            changed = true;
        }
        if (dropped.length > 0) {
            removeMany(dropped);
            warnNoSpace(dropped.length > 1 ? "ярлыки" : "ярлык");
            return;
        }
        if (changed) save();
    }

    Timer {
        id: fitTimer
        interval: 300
        onTriggered: root.fitToGrid()
    }

    // ---------- mutations ----------
    function _newId() {
        return "shortcut_" + Date.now() + "_" + Math.floor(Math.random() * 100000);
    }

    function _normalize(data) {
        let kind = kinds.includes(data.kind) ? data.kind : "command";
        return {
            kind: kind,
            name: String(data.name ?? "").trim(),
            icon: String(data.icon ?? "").trim(),
            target: String(data.target ?? "").trim()
        };
    }

    /** Add a shortcut. `data` = { kind, name, icon, target }. Optional cell hint (col,row). */
    function add(data, col, row) {
        const d = _normalize(data);
        if (d.name === "") d.name = defaultName(d.kind, d.target);
        // Without a visible grid (editor process) leave it unplaced: the shell places it.
        const taken = _occupied();
        if (hasLayer && !_hasFreeCell(taken)) { warnNoSpace("ярлык"); return ""; }
        const p = !hasLayer ? { col: -1, row: -1 }
            : (col !== undefined && row !== undefined) ? _nearestFree(col, row, taken) : _firstFree(taken);
        const sid = _newId();
        lm.append({ sid: sid, kind: d.kind, name: d.name, icon: d.icon, target: d.target, col: p.col, row: p.row, inGroup: "" });
        save();
        return sid;
    }

    // ---------- app folders (groups) ----------
    /** Items inside a group, in their stored order. Read `revision` in bindings for updates. */
    function childrenOf(gid) {
        const out = [];
        for (let i = 0; i < lm.count; i++) {
            const it = lm.get(i);
            if (it.inGroup === gid) out.push({ sid: it.sid, kind: it.kind, name: it.name, icon: it.icon, target: it.target, order: it.row });
        }
        out.sort((a, b) => a.order - b.order);
        return out;
    }

    function isGroup(sid) { return find(sid)?.kind === "group"; }

    /** Create an empty app folder at (col,row) or the first free cell. Returns its id. */
    function createGroup(name, col, row) {
        const taken = _occupied();
        const p = (col !== undefined && row !== undefined) ? _nearestFree(col, row, taken) : _firstFree(taken);
        const sid = "group_" + Date.now() + "_" + Math.floor(Math.random() * 100000);
        lm.append({ sid: sid, kind: "group", name: name || "Папка", icon: "", target: "", col: p.col, row: p.row, inGroup: "" });
        save();
        return sid;
    }

    /** Put shortcuts into a group (groups themselves can't be nested). */
    function addToGroup(ids, gid) {
        if (!isGroup(gid)) return;
        let order = childrenOf(gid).reduce((m, c) => Math.max(m, c.order + 1), 0);
        for (const s of ids) {
            const i = indexOfId(s);
            if (i < 0 || s === gid || lm.get(i).kind === "group" || lm.get(i).kind === "trash" || lm.get(i).inGroup === gid) continue;
            lm.setProperty(i, "inGroup", gid);
            lm.setProperty(i, "col", 0);
            lm.setProperty(i, "row", order++);
        }
        save();
    }

    /** Take a shortcut out of its group onto the desktop, near (col,row) or next to the group. */
    function removeFromGroup(sid, col, row) {
        const i = indexOfId(sid);
        if (i < 0 || lm.get(i).inGroup === "") return;
        const g = find(lm.get(i).inGroup);
        const taken = _occupied();
        if (hasLayer && !_hasFreeCell(taken)) { warnNoSpace("ярлык"); return; }
        const p = (col !== undefined && row !== undefined) ? _nearestFree(col, row, taken)
            : g ? _nearestFree(g.col, g.row + 1, taken) : _firstFree(taken);
        lm.setProperty(i, "inGroup", "");
        lm.setProperty(i, "col", p.col);
        lm.setProperty(i, "row", p.row);
        save();
    }

    /** Move a shortcut to position `index` inside its group. */
    function reorderInGroup(gid, sid, index) {
        const list = childrenOf(gid).map(c => c.sid).filter(x => x !== sid);
        index = Math.max(0, Math.min(list.length, index));
        list.splice(index, 0, sid);
        list.forEach((x, n) => lm.setProperty(indexOfId(x), "row", n));
        save();
    }

    /** Remove the group but keep its shortcuts: they go back onto the desktop. */
    function ungroup(gid) {
        const g = find(gid);
        if (!g || g.kind !== "group") return;
        const col = g.col, row = g.row;
        // the group's own cell is freed, its apps need one cell each
        if (hasLayer && freeCellCount(_occupied({ [gid]: true })) < childrenOf(gid).length) { warnNoSpace("ярлыки из папки"); return; }
        isUngrouping = true;
        removeMany([gid]);
        isUngrouping = false;
        const taken = _occupied();
        for (const c of childrenOf(gid)) {
            const i = indexOfId(c.sid);
            const p = _nearestFree(col, row, taken);
            taken[_key(p.col, p.row)] = true;
            lm.setProperty(i, "inGroup", "");
            lm.setProperty(i, "col", p.col);
            lm.setProperty(i, "row", p.row);
        }
        save();
    }

    function update(sid, data) {
        const i = indexOfId(sid);
        if (i < 0) return;
        const d = _normalize(data);
        for (const k of ["kind", "name", "icon", "target"])
            if (lm.get(i)[k] !== d[k]) lm.setProperty(i, k, d[k]);
        save();
    }

    function rename(sid, name) {
        const i = indexOfId(sid);
        name = String(name ?? "").trim();
        if (i < 0 || name === "") return;
        lm.setProperty(i, "name", name);
        save();
    }

    /** Delete items. Deleting an app folder deletes the shortcuts inside it too (unless ungrouping). */
    function removeMany(ids) {
        const del = {};
        for (const s of ids) del[s] = true;
        const groups = {};
        if (!isUngrouping)
            for (const s of ids) if (find(s)?.kind === "group") groups[s] = true;
        for (let i = lm.count - 1; i >= 0; i--) {
            const it = lm.get(i);
            if (it.kind === "trash") continue; // hidden via setShowTrash(false), never deleted
            if (del[it.sid] || (it.inGroup !== "" && groups[it.inGroup])) lm.remove(i);
        }
        save();
    }
    property bool isUngrouping: false

    function duplicate(sid) {
        const it = find(sid);
        if (!it || it.kind === "group" || it.kind === "trash") return "";
        return add({ kind: it.kind, name: it.name + " (копия)", icon: it.icon, target: it.target }, it.col, it.row + 1);
    }

    /** Move a set of items by a cell delta; collisions go to the nearest free cell. */
    function moveMany(ids, dCol, dRow) {
        if (!ids.length || (dCol === 0 && dRow === 0)) return;
        const moving = {};
        for (const s of ids) moving[s] = true;

        const list = ids.map(s => find(s)).filter(x => x && x.inGroup === "").map(it => ({ sid: it.sid, col: it.col, row: it.row }));
        if (!list.length) return;
        // Clamp delta so the whole group stays inside the grid.
        const minC = Math.min(...list.map(e => e.col)), maxC = Math.max(...list.map(e => e.col));
        const minR = Math.min(...list.map(e => e.row)), maxR = Math.max(...list.map(e => e.row));
        dCol = Math.max(-minC, Math.min(gridCols - 1 - maxC, dCol));
        dRow = Math.max(-minR, Math.min(gridRows - 1 - maxR, dRow));
        if (dCol === 0 && dRow === 0) return;

        const taken = _occupied(moving);
        // Items farther along the move direction settle first.
        list.sort((a, b) => ((b.col - a.col) * Math.sign(dCol || 1)) || ((b.row - a.row) * Math.sign(dRow || 1)));
        for (const e of list) {
            const p = _nearestFree(e.col + dCol, e.row + dRow, taken);
            taken[_key(p.col, p.row)] = true;
            const i = indexOfId(e.sid);
            lm.setProperty(i, "col", p.col);
            lm.setProperty(i, "row", p.row);
        }
        save();
    }

    /** Re-pack everything into a tidy grid. by: "name" | "kind" */
    function arrange(by) {
        const order = { trash: -2, group: -1, folder: 0, app: 1, command: 2, file: 3, url: 4 };
        const items = [];
        for (let i = 0; i < lm.count; i++) {
            const it = lm.get(i);
            if (it.inGroup !== "") continue;
            items.push({ i: i, name: it.name.toLowerCase(), kind: order[it.kind] ?? 9 });
        }
        items.sort((a, b) => (by === "kind" ? a.kind - b.kind : 0) || a.name.localeCompare(b.name));
        const taken = Object.assign({}, blockedCells);
        items.forEach(e => {
            const p = _firstFree(taken);
            taken[_key(p.col, p.row)] = true;
            lm.setProperty(e.i, "col", p.col);
            lm.setProperty(e.i, "row", p.row);
        });
        save();
    }

    // ---------- launching ----------
    function launch(sid) {
        const it = find(sid);
        if (!it || !it.target || it.kind === "group") return;
        switch (it.kind) {
        case "trash":
            Quickshell.execDetached(["kioclient", "exec", "trash:/"]);
            break;
        case "app": {
            const entry = _desktopEntry(it.target);
            if (entry) entry.execute();
            else Quickshell.execDetached(["gtk-launch", it.target]);
            break;
        }
        case "folder":
        case "file":
        case "url":
            Quickshell.execDetached(["xdg-open", _expand(it.target)]);
            break;
        default:
            Quickshell.execDetached(["bash", "-c", it.target]);
        }
    }

    /** Open the folder containing a file/folder shortcut target. */
    function openLocation(sid) {
        const it = find(sid);
        if (!it || !(it.kind === "file" || it.kind === "folder")) return;
        const p = _expand(it.target).replace(/\/+$/, "");
        const dir = p.substring(0, p.lastIndexOf("/")) || "/";
        Quickshell.execDetached(["xdg-open", dir]);
    }

    /** Open the properties editor (separate window). Empty sid = create new. */
    function openEditor(sid, kind) {
        const env = ["env"];
        if (sid) env.push("QS_SHORTCUT_ID=" + sid);
        if (kind) env.push("QS_SHORTCUT_KIND=" + kind);
        Quickshell.execDetached(env.concat(["quickshell", "-p", Quickshell.shellPath("shortcut-editor.qml")]));
    }

    function _expand(p) {
        if (p.startsWith("~/")) return Quickshell.env("HOME") + p.substring(1);
        return p;
    }

    function defaultName(kind, target) {
        if (kind === "app") return _desktopEntry(target)?.name ?? target;
        if (kind === "folder" || kind === "file") {
            const p = target.replace(/\/+$/, "");
            return p.substring(p.lastIndexOf("/") + 1) || p;
        }
        if (kind === "url") return target.replace(/^[a-z]+:\/\//, "").split("/")[0];
        return target.split(" ")[0];
    }

    /** Create shortcuts from dropped file:// URLs (drag & drop from a file manager). */
    function addFromUrls(urls, col, row, isDirFn) {
        const ids = [];
        let c = col, r = row;
        for (const u of urls) {
            const s = String(u);
            if (!s.startsWith("file://")) {
                ids.push(add({ kind: "url", target: s }, c, r));
                r++;
                continue;
            }
            const path = decodeURIComponent(s.substring(7));
            if (path.endsWith(".desktop")) {
                const id = path.substring(path.lastIndexOf("/") + 1).replace(/\.desktop$/, "");
                const entry = _desktopEntry(id);
                if (entry) { ids.push(add({ kind: "app", target: id, name: entry.name }, c, r)); r++; continue; }
            }
            ids.push(add({ kind: isDirFn && isDirFn(path) ? "folder" : "file", target: path }, c, r));
            r++;
        }
        return ids.filter(x => x !== "");
    }

    function setShowShortcuts(v) { showShortcuts = v; save(); }
    function setIconSize(v) { iconSize = v; save(); }
    function setSingleClick(v) { singleClick = v; save(); }

    // ---------- persistence ----------
    function _migrate(s, n, oldGrid) {
        // v1: { id, name, icon, isFolder, command, col, row } (+ legacy pixel x/y)
        let col = s.col, row = s.row;
        if (col === undefined && s.x !== undefined) {
            const cw = [80, 96, 116][oldGrid] ?? 96, ch = [96, 112, 136][oldGrid] ?? 112;
            col = Math.max(0, Math.round((s.x - 12) / cw));
            row = Math.max(0, Math.round((s.y - 12) / ch));
        }
        let kind = s.kind, target = s.target, icon = s.icon || "";
        if (kind === undefined) {
            kind = s.isFolder ? "folder" : "command";
            target = s.command || "";
            // Old default icons were Material symbol names.
            if (icon === "terminal" || icon === "folder") icon = "";
        }
        return {
            sid: s.id || ("shortcut_migrated_" + n),
            kind: kinds.includes(kind) ? kind : "command",
            name: s.name || "",
            icon: icon,
            target: target || "",
            col: col === undefined ? -1 : col,
            row: row === undefined ? -1 : row,
            inGroup: s.inGroup || ""
        };
    }

    function _parse(text) {
        if (!text || !text.trim()) return; // never wipe on an empty read
        let data;
        try { data = JSON.parse(text); } catch (e) {
            console.log("[DesktopShortcuts] parse error: " + e);
            return;
        }
        const legacy = data.version === undefined;
        let savedSize = data.iconSize !== undefined ? data.iconSize : data.gridSize;
        if (savedSize !== undefined) {
            // Before v3 the presets started with a 32 px "small" one (since removed).
            if ((data.version || 0) < 3) savedSize -= 1;
            iconSize = Math.max(0, Math.min(sizePresets.length - 1, savedSize));
        }
        if (data.showShortcuts !== undefined) showShortcuts = data.showShortcuts;
        if (data.singleClick !== undefined) singleClick = data.singleClick;
        if (data.showTrash !== undefined) showTrash = data.showTrash;
        if (data.trashStyle !== undefined) trashStyle = data.trashStyle;
        if (data.showBadges !== undefined) showBadges = data.showBadges;
        if (data.screen !== undefined) screen = data.screen;
        if (data.widgets !== undefined && typeof data.widgets === "object") widgetRects = data.widgets;

        const incoming = (data.shortcuts || []).map((s, n) => _migrate(s, n, data.gridSize ?? 1));

        // Update in place when the id list is unchanged (keeps delegates alive).
        let same = incoming.length === lm.count;
        for (let i = 0; same && i < incoming.length; i++)
            if (lm.get(i).sid !== incoming[i].sid) same = false;
        if (same) {
            incoming.forEach((e, i) => {
                for (const k of ["kind", "name", "icon", "target", "col", "row", "inGroup"])
                    if (lm.get(i)[k] !== e[k]) lm.setProperty(i, k, e[k]);
            });
        } else {
            lm.clear();
            incoming.forEach(e => lm.append(e));
        }
        // Shortcuts whose group no longer exists go back to the desktop.
        for (let i = 0; i < lm.count; i++) {
            const g = lm.get(i).inGroup;
            if (g !== "" && find(g)?.kind !== "group") {
                lm.setProperty(i, "inGroup", "");
                lm.setProperty(i, "col", -1);
            }
        }
        revision++;
        loaded = true;
        if (legacy) save();
        fitTimer.restart();
    }

    function _serialize() {
        const arr = [];
        for (let i = 0; i < lm.count; i++) {
            const it = lm.get(i);
            const e = { id: it.sid, kind: it.kind, name: it.name, icon: it.icon, target: it.target, col: it.col, row: it.row };
            if (it.inGroup !== "") e.inGroup = it.inGroup;
            arr.push(e);
        }
        return JSON.stringify({
            version: 3,
            iconSize: iconSize,
            showShortcuts: showShortcuts,
            singleClick: singleClick,
            showTrash: showTrash,
            trashStyle: trashStyle,
            showBadges: showBadges,
            widgets: widgetRects,
            screen: screen,
            shortcuts: arr
        }, null, 2);
    }

    function save() {
        revision++;
        if (!loaded) return;
        saveDebounce.restart();
    }

    /** Write immediately (used by the editor window right before it exits). */
    function flush() {
        if (!loaded) return;
        saveDebounce.stop();
        const text = _serialize();
        _lastWritten = text;
        fileView.blockWrites = true;
        fileView.setText(text);
    }

    Timer {
        id: saveDebounce
        interval: 150
        onTriggered: {
            const text = root._serialize();
            root._lastWritten = text;
            fileView.setText(text);
        }
    }

    FileView {
        id: fileView
        path: Qt.resolvedUrl(`${Directories.state}/user/desktop_shortcuts.json`)
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const t = fileView.text();
            if (t === root._lastWritten) return; // our own write
            root._parse(t);
        }
        onLoadFailed: error => {
            if (error == FileViewError.FileNotFound) {
                root.loaded = true;
                root.save();
            } else {
                console.log("[DesktopShortcuts] load error: " + error);
            }
        }
    }
}
