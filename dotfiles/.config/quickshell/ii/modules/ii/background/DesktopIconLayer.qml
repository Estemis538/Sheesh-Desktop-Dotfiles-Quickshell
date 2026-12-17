pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common

/**
 * Desktop icon layer (Windows / KDE-style).
 *
 * One MouseArea handles all pointer input by grid cell hit-testing, so there are
 * no per-delegate gesture conflicts:
 *   click = select (or open, in single-click mode), Ctrl+click = toggle,
 *   double click = open, drag icon = move selection (snaps to grid),
 *   drag on empty space = rubber-band selection, right click = menus.
 * Keyboard (after clicking the desktop): Enter = open, Delete = remove,
 *   F2 = rename, Ctrl+A = select all, arrows = move selection, Esc = deselect.
 * Files/folders/.desktop entries dropped from a file manager become shortcuts.
 *
 * The grid lives inside the work area (screen minus reserved bar/dock space).
 */
FocusScope {
    id: root

    property string screenName: ""
    // Hyprland reserved area [left, top, right, bottom]
    property var reserved: [0, 0, 0, 0]
    readonly property bool active: DesktopShortcuts.isScreenActive(screenName)

    signal desktopMenuRequested(real x, real y)
    signal iconMenuRequested(var ids, real x, real y)
    // App folder clicked: (x, y) = center of its icon in layer coordinates
    signal groupOpenRequested(string gid, real x, real y)

    readonly property int cellW: DesktopShortcuts.cellW
    readonly property int cellH: DesktopShortcuts.cellH
    readonly property int originX: (reserved[0] ?? 0) + DesktopShortcuts.margin
    readonly property int originY: (reserved[1] ?? 0) + DesktopShortcuts.margin
    readonly property int areaW: width - (reserved[0] ?? 0) - (reserved[2] ?? 0) - 2 * DesktopShortcuts.margin
    readonly property int areaH: height - (reserved[1] ?? 0) - (reserved[3] ?? 0) - 2 * DesktopShortcuts.margin
    readonly property int cols: Math.max(1, Math.floor(areaW / cellW))
    readonly property int rows: Math.max(1, Math.floor(areaH / cellH))

    // Selected ids as a set. Always reassign (never mutate) so bindings update.
    property var selected: ({})
    property string cursorId: ""        // keyboard focus item
    property string renamingId: ""
    property int hoverIndex: -1
    property string launchingId: ""

    property bool dragging: false
    property real dragDX: 0
    property real dragDY: 0
    property bool banding: false
    property rect band: Qt.rect(0, 0, 0, 0)

    Binding { when: root.active && root.width > 0; target: DesktopShortcuts; property: "gridCols"; value: root.cols }
    Binding { when: root.active && root.height > 0; target: DesktopShortcuts; property: "gridRows"; value: root.rows }
    Binding { when: root.active; target: DesktopShortcuts; property: "hasLayer"; value: true }
    Binding { when: root.active; target: DesktopShortcuts; property: "gridOriginX"; value: root.originX }
    Binding { when: root.active; target: DesktopShortcuts; property: "gridOriginY"; value: root.originY }

    // ---------- selection ----------
    function selectedIds() { return Object.keys(selected); }
    function isSelected(sid) { return selected[sid] === true; }
    function selectOnly(sid) { const s = {}; s[sid] = true; selected = s; cursorId = sid; }
    function clearSelection() { selected = ({}); }
    function toggle(sid) {
        const s = Object.assign({}, selected);
        if (s[sid]) delete s[sid]; else s[sid] = true;
        selected = s;
        cursorId = sid;
    }
    function selectAll() {
        const s = {};
        const m = DesktopShortcuts.model;
        for (let i = 0; i < m.count; i++) if (m.get(i).inGroup === "") s[m.get(i).sid] = true;
        selected = s;
    }

    // Drop selection entries whose item no longer exists.
    Connections {
        target: DesktopShortcuts.model
        function onCountChanged() {
            const s = {};
            for (const k of Object.keys(root.selected))
                if (DesktopShortcuts.indexOfId(k) >= 0) s[k] = true;
            root.selected = s;
            if (root.renamingId && DesktopShortcuts.indexOfId(root.renamingId) < 0) root.renamingId = "";
        }
    }

    // ---------- actions (also used by the context menu) ----------
    function open(ids) {
        for (const sid of ids) {
            const it = DesktopShortcuts.find(sid);
            if (!it) continue;
            if (it.kind === "group") {
                // A folder opens its window instead of launching anything.
                if (ids.length === 1) groupOpenRequested(sid, cellX(it.col) + cellW / 2, cellY(it.row) + cellH / 2);
                continue;
            }
            DesktopShortcuts.launch(sid);
            launchingId = sid;
        }
        launchTimer.restart();
    }
    /** Cell under a point in layer coordinates (clamped to the grid). */
    function cellAt(x, y) {
        return { col: Math.max(0, Math.min(cols - 1, colAt(x))), row: Math.max(0, Math.min(rows - 1, rowAt(y))) };
    }
    function startRename(sid) {
        if (!sid) return;
        selectOnly(sid);
        renamingId = sid;
    }
    function removeSelected() {
        const ids = selectedIds();
        if (ids.length) DesktopShortcuts.removeMany(ids);
    }

    // ---------- geometry ----------
    function cellX(col) { return originX + col * cellW; }
    function cellY(row) { return originY + row * cellH; }
    function colAt(mx) { return Math.floor((mx - originX) / cellW); }
    function rowAt(my) { return Math.floor((my - originY) / cellH); }
    function hitIndex(mx, my) {
        if (mx < originX || my < originY) return -1;
        const col = colAt(mx), row = rowAt(my);
        if (col >= cols || row >= rows) return -1;
        return DesktopShortcuts.indexAtCell(col, row);
    }

    // ---------- icons ----------
    Repeater {
        model: root.active ? DesktopShortcuts.model : null
        delegate: DesktopIcon {
            id: del
            required property int index
            required property string sid
            required property string kind
            required property string name
            required property string icon
            required property string target
            required property int col
            required property int row
            required property string inGroup

            itemKind: del.kind
            groupId: del.sid
            dropHover: (root.dragging && root._dropGroupId === del.sid) || root._extDropTrashId === del.sid
            iconSpec: del.icon
            itemTarget: del.target
            label: del.name
            selected: root.isSelected(del.sid)
            hovered: root.hoverIndex === del.index && !root.dragging
            launching: root.launchingId === del.sid
            renaming: root.renamingId === del.sid
            dragActive: root.dragging && selected
            visible: del.inGroup === "" && del.col >= 0 && del.col < root.cols && del.row < root.rows
            baseX: root.cellX(del.col)
            baseY: root.cellY(del.row)
            dragDX: root.dragDX
            dragDY: root.dragDY

            onRenameFinished: (text, accepted) => {
                if (root.renamingId !== del.sid) return;
                root.renamingId = "";
                if (accepted) DesktopShortcuts.rename(del.sid, text);
                root.forceActiveFocus();
            }
        }
    }

    // ---------- widget hitboxes (cells reserved by desktop widgets) ----------
    readonly property var hitboxCfg: Config.options.background.desktopGrid
    readonly property color hitboxBase: DesktopShortcuts.styledColor(hitboxCfg?.hitboxColor ?? "#ff5a5a",
        hitboxCfg?.hitboxSaturation, hitboxCfg?.hitboxBrightness)
    readonly property color selectionBase: DesktopShortcuts.styledColor(hitboxCfg?.selectionColor ?? "#80b3ff",
        hitboxCfg?.selectionSaturation, hitboxCfg?.selectionBrightness)
    readonly property color hitboxFill: Qt.alpha(hitboxBase, hitboxCfg?.hitboxFillOpacity ?? 0.1)
    readonly property color hitboxBorder: Qt.alpha(hitboxBase, hitboxCfg?.hitboxBorderOpacity ?? 0.35)
    readonly property int hitboxBorderWidth: hitboxCfg?.hitboxBorderWidth ?? 1

    Repeater {
        model: (root.dragging || (root.hitboxCfg?.hitboxAlwaysShow ?? false)) ? Object.keys(DesktopShortcuts.blockedCells) : []
        delegate: Rectangle {
            required property string modelData
            readonly property var cr: modelData.split(",").map(Number)
            x: root.cellX(cr[0]) + 3
            y: root.cellY(cr[1]) + 3
            width: root.cellW - 6
            height: root.cellH - 6
            radius: Appearance.rounding.small
            color: root.hitboxFill
            border.color: root.hitboxBorder
            border.width: root.hitboxBorderWidth
        }
    }

    // Drop target preview (hidden when dropping into an app folder)
    Rectangle {
        visible: root.dragging && root._dropGroupId === ""
        x: root.cellX(root._dropCol) + 3
        y: root.cellY(root._dropRow) + 3
        width: root.cellW - 6
        height: root.cellH - 6
        radius: Appearance.rounding.small
        readonly property bool blocked: DesktopShortcuts.isBlocked(root._dropCol, root._dropRow)
        color: blocked ? Qt.alpha(root.hitboxBase, Math.min(1, (root.hitboxCfg?.hitboxFillOpacity ?? 0.1) + 0.05)) : Qt.rgba(1, 1, 1, 0.07)
        border.color: blocked ? Qt.alpha(root.hitboxBase, Math.min(1, (root.hitboxCfg?.hitboxBorderOpacity ?? 0.35) + 0.25)) : Qt.rgba(1, 1, 1, 0.35)
        border.width: 1
    }

    // Rubber band
    Rectangle {
        visible: root.banding
        x: root.band.x; y: root.band.y
        width: root.band.width; height: root.band.height
        color: Qt.alpha(root.selectionBase, root.hitboxCfg?.selectionFillOpacity ?? 0.18)
        border.color: Qt.alpha(root.selectionBase, root.hitboxCfg?.selectionBorderOpacity ?? 0.75)
        border.width: root.hitboxCfg?.selectionBorderWidth ?? 1
    }

    property int _pressIndex: -1
    property string _dropGroupId: ""   // app folder or recycle bin under the cursor while dragging
    property string _extDropTrashId: "" // recycle bin under a file being dragged in from a file manager
    function trashAt(x, y) {
        const i = hitIndex(x, y);
        const it = i >= 0 ? DesktopShortcuts.model.get(i) : null;
        return (it && it.kind === "trash") ? it.sid : "";
    }
    property int _dropCol: 0
    property int _dropRow: 0

    Timer {
        id: launchTimer
        interval: 220
        onTriggered: root.launchingId = ""
    }

    // ---------- pointer ----------
    MouseArea {
        id: area
        anchors.fill: parent
        enabled: root.active
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        preventStealing: true
        cursorShape: DesktopShortcuts.singleClick && root.hoverIndex >= 0 ? Qt.PointingHandCursor : Qt.ArrowCursor

        property real pressX: 0
        property real pressY: 0
        property bool pressedWasSelected: false
        property bool ctrl: false
        property bool shift: false
        property var baseSelection: ({})

        function itemId(i) { return i >= 0 && i < DesktopShortcuts.model.count ? DesktopShortcuts.model.get(i).sid : ""; }

        onPositionChanged: mouse => {
            if (!(mouse.buttons & Qt.LeftButton)) {
                root.hoverIndex = root.hitIndex(mouse.x, mouse.y);
                return;
            }
            const dx = mouse.x - pressX, dy = mouse.y - pressY;
            if (!root.dragging && !root.banding && dx * dx + dy * dy > 36) {
                if (root._pressIndex >= 0) {
                    root.dragging = true;
                } else {
                    root.banding = true;
                    baseSelection = (ctrl || shift) ? Object.assign({}, root.selected) : ({});
                }
            }
            if (root.dragging) {
                root.dragDX = dx;
                root.dragDY = dy;
                const a = DesktopShortcuts.model.get(root._pressIndex);
                root._dropCol = Math.max(0, Math.min(root.cols - 1, Math.round((root.cellX(a.col) + dx - root.originX) / root.cellW)));
                root._dropRow = Math.max(0, Math.min(root.rows - 1, Math.round((root.cellY(a.row) + dy - root.originY) / root.cellH)));
                // Hovering a folder (that isn't being dragged itself) = drop into it.
                const gi = root.hitIndex(mouse.x, mouse.y);
                const g = gi >= 0 ? DesktopShortcuts.model.get(gi) : null;
                root._dropGroupId = (g && (g.kind === "group" || g.kind === "trash") && !root.isSelected(g.sid)) ? g.sid : "";
            } else if (root.banding) {
                const x = Math.max(0, Math.min(pressX, mouse.x)), y = Math.max(0, Math.min(pressY, mouse.y));
                const w = Math.min(root.width, Math.max(pressX, mouse.x)) - x;
                const h = Math.min(root.height, Math.max(pressY, mouse.y)) - y;
                root.band = Qt.rect(x, y, w, h);
                const sel = Object.assign({}, baseSelection);
                const m = DesktopShortcuts.model;
                const inset = 6;
                for (let i = 0; i < m.count; i++) {
                    const it = m.get(i);
                    if (it.inGroup !== "") continue;
                    const ix = root.cellX(it.col) + inset, iy = root.cellY(it.row) + inset;
                    if (ix < x + w && ix + root.cellW - 2 * inset > x && iy < y + h && iy + root.cellH - 2 * inset > y)
                        sel[it.sid] = true;
                }
                root.selected = sel;
            }
        }

        onExited: root.hoverIndex = -1

        onPressed: mouse => {
            root.forceActiveFocus();
            if (root.renamingId !== "") root.renamingId = "";
            pressX = mouse.x; pressY = mouse.y;
            root._pressIndex = root.hitIndex(mouse.x, mouse.y);
            ctrl = (mouse.modifiers & Qt.ControlModifier) !== 0;
            shift = (mouse.modifiers & Qt.ShiftModifier) !== 0;
            if (mouse.button === Qt.RightButton) return; // handled on click
            if (root._pressIndex >= 0) {
                const sid = itemId(root._pressIndex);
                pressedWasSelected = root.isSelected(sid);
                if (ctrl) root.toggle(sid);
                else if (!pressedWasSelected) root.selectOnly(sid);
            } else if (!ctrl && !shift) {
                root.clearSelection();
            }
        }

        onReleased: mouse => {
            if (mouse.button !== Qt.LeftButton) return;
            if (root.dragging) {
                const a = DesktopShortcuts.model.get(root._pressIndex);
                const ids = root.selectedIds();
                const dCol = root._dropCol - a.col, dRow = root._dropRow - a.row;
                const gid = root._dropGroupId;
                root.dragging = false;
                root.dragDX = 0; root.dragDY = 0;
                root._dropGroupId = "";
                if (gid !== "" && DesktopShortcuts.find(gid)?.kind === "trash") {
                    // Shortcuts thrown into the recycle bin are just removed from the desktop;
                    // the apps/files they point to are untouched and nothing goes to the trash.
                    DesktopShortcuts.removeMany(DesktopShortcuts.trashableShortcuts(ids));
                    root.clearSelection();
                } else if (gid !== "") {
                    DesktopShortcuts.addToGroup(ids, gid);
                    // Folders that were dragged along stay where they were dropped next to it.
                    const groupsMoved = ids.filter(s => DesktopShortcuts.isGroup(s));
                    if (groupsMoved.length) DesktopShortcuts.moveMany(groupsMoved, dCol, dRow);
                    root.clearSelection();
                } else {
                    DesktopShortcuts.moveMany(ids, dCol, dRow);
                }
            } else if (root.banding) {
                root.banding = false;
            } else if (root._pressIndex >= 0 && !ctrl && !shift) {
                const sid = itemId(root._pressIndex);
                if (DesktopShortcuts.singleClick) root.open([sid]);
                else if (pressedWasSelected) root.selectOnly(sid); // collapse multi-selection
            }
            root._pressIndex = -1;
        }

        onCanceled: {
            root.dragging = false; root.banding = false;
            root.dragDX = 0; root.dragDY = 0;
            root._dropGroupId = "";
            root._pressIndex = -1;
        }

        onClicked: mouse => {
            if (mouse.button !== Qt.RightButton) return;
            const hit = root.hitIndex(mouse.x, mouse.y);
            if (hit >= 0) {
                const sid = itemId(hit);
                if (!root.isSelected(sid)) root.selectOnly(sid);
                root.iconMenuRequested(root.selectedIds(), mouse.x, mouse.y);
            } else {
                root.clearSelection();
                root.desktopMenuRequested(mouse.x, mouse.y);
            }
        }

        onDoubleClicked: mouse => {
            if (mouse.button !== Qt.LeftButton || DesktopShortcuts.singleClick) return;
            const hit = root.hitIndex(mouse.x, mouse.y);
            if (hit < 0) return;
            const sid = itemId(hit);
            root.selectOnly(sid);
            root.open([sid]);
        }
    }

    // ---------- keyboard ----------
    function _moveCursor(dc, dr, extend) {
        const m = DesktopShortcuts.model;
        if (m.count === 0) return;
        const cur = DesktopShortcuts.find(cursorId);
        if (!cur) { selectOnly(m.get(0).sid); return; }
        // Nearest item in the pressed direction.
        let best = null, bestScore = 1e9;
        for (let i = 0; i < m.count; i++) {
            const it = m.get(i);
            if (it.inGroup !== "") continue;
            const ddc = it.col - cur.col, ddr = it.row - cur.row;
            const along = dc !== 0 ? ddc * dc : ddr * dr;
            const across = dc !== 0 ? Math.abs(ddr) : Math.abs(ddc);
            if (along <= 0) continue;
            const score = along + across * 3;
            if (score < bestScore) { bestScore = score; best = it; }
        }
        if (!best) return;
        if (extend) {
            const s = Object.assign({}, selected);
            s[best.sid] = true;
            selected = s;
            cursorId = best.sid;
        } else {
            selectOnly(best.sid);
        }
    }

    Keys.onPressed: event => {
        if (root.renamingId !== "") return;
        const ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
        const shift = (event.modifiers & Qt.ShiftModifier) !== 0;
        switch (event.key) {
        case Qt.Key_Return:
        case Qt.Key_Enter:
            root.open(root.selectedIds()); break;
        case Qt.Key_Delete:
            root.removeSelected(); break;
        case Qt.Key_F2:
            root.startRename(root.cursorId && root.isSelected(root.cursorId) ? root.cursorId : root.selectedIds()[0]); break;
        case Qt.Key_A:
            if (!ctrl) return;
            root.selectAll(); break;
        case Qt.Key_Escape:
            root.clearSelection(); break;
        case Qt.Key_Left: root._moveCursor(-1, 0, shift); break;
        case Qt.Key_Right: root._moveCursor(1, 0, shift); break;
        case Qt.Key_Up: root._moveCursor(0, -1, shift); break;
        case Qt.Key_Down: root._moveCursor(0, 1, shift); break;
        default: return;
        }
        event.accepted = true;
    }

    // ---------- drag & drop from file managers ----------
    DropArea {
        anchors.fill: parent
        enabled: root.active
        onPositionChanged: drag => root._extDropTrashId = root.trashAt(drag.x, drag.y)
        onExited: root._extDropTrashId = ""
        onDropped: drop => {
            root._extDropTrashId = "";
            if (!drop.hasUrls) return;
            // Files dropped on the recycle bin go to the system trash
            if (root.trashAt(drop.x, drop.y) !== "") {
                const files = drop.urls.map(u => String(u)).filter(u => u.startsWith("file://"))
                    .map(u => decodeURIComponent(u.substring(7)));
                DesktopShortcuts.trashFiles(files);
                drop.acceptProposedAction();
                return;
            }
            dirCheck.dropCol = Math.max(0, Math.min(root.cols - 1, root.colAt(drop.x)));
            dirCheck.dropRow = Math.max(0, Math.min(root.rows - 1, root.rowAt(drop.y)));
            dirCheck.urls = drop.urls.map(u => String(u));
            const paths = dirCheck.urls.filter(u => u.startsWith("file://")).map(u => decodeURIComponent(u.substring(7)));
            dirCheck.command = ["bash", "-c", 'for p in "$@"; do [ -d "$p" ] && printf "%s\\n" "$p"; done; true', "_"].concat(paths);
            dirCheck.running = true;
            drop.acceptProposedAction();
        }
    }

    Process {
        id: dirCheck
        property var urls: []
        property int dropCol: 0
        property int dropRow: 0
        stdout: StdioCollector {
            onStreamFinished: {
                const dirs = {};
                for (const l of text.split("\n")) if (l) dirs[l] = true;
                DesktopShortcuts.addFromUrls(dirCheck.urls, dirCheck.dropCol, dirCheck.dropRow, p => dirs[p] === true);
            }
        }
    }
}
