pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Qt5Compat.GraphicalEffects as GE
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/*
 * Widget edit mode overlay for one screen:
 *  - dims the desktop a little,
 *  - slides a frosted gallery sheet up from the bottom with category chips and widget tiles,
 *  - drag a tile out to put the widget on the desktop, drag a desktop widget onto the
 *    sheet to take it off, drop anything on "Избранное" to favourite it.
 */
Item {
    id: root

    required property string screenName
    required property Item canvas          // WidgetCanvas: desktop widget coordinates
    property Item blurSource: null         // wallpaper item, blurred behind the sheet

    readonly property bool shown: DesktopWidgets.editMode && DesktopWidgets.editScreen === screenName && !GlobalStates.screenLocked
    visible: shown || sheet.opacity > 0

    // ───────────── hit testing (root coords == window coords) ─────────────
    function sheetContains(x, y) {
        if (!shown || collapsed) return false;
        const sx = (root.width - sheet.width) / 2, sy = sheet.openY;
        return x >= sx - 12 && y >= sy - 24 && x <= sx + sheet.width + 12 && y <= sy + sheet.height + 12;
    }

    // ───────────── auto-hide while dragging ─────────────
    // Grabbing a widget slides the sheet down to a small pill so the bottom of the desktop is free.
    // Bringing the dragged widget to the pill opens the sheet again (drop there to remove),
    // moving away from the opened sheet hides it once more.
    readonly property bool dragging: DesktopWidgets.draggingId !== ""
    property bool peek: false
    // Swiped down by hand (handle on top of the sheet): stays a pill until clicked / swiped up
    property bool manualHidden: false
    readonly property bool collapsed: dragging ? !peek : manualHidden
    function pillContains(x, y) {
        const m = 36;
        return x >= pill.x - m && x <= pill.x + pill.width + m && y >= pill.restY - m;
    }
    function updatePeek(x, y) {
        if (!dragging) return;
        if (collapsed) {
            if (pillContains(x, y)) peek = true;
        } else if (!sheetContains(x, y)) {
            peek = false;
        }
    }
    Connections {
        target: DesktopWidgets
        // a desktop widget drag starts collapsed; a gallery tile drag starts with the sheet open
        function onDraggingIdChanged() { root.peek = DesktopWidgets.draggingId !== "" && root.draggedTileId !== ""; }
    }
    function chipAt(x, y) {
        for (let i = 0; i < chipRepeater.count; i++) {
            const c = chipRepeater.itemAt(i);
            if (!c) continue;
            const p = c.mapFromItem(root, x, y);
            if (p.x >= -4 && p.y >= -6 && p.x <= c.width + 4 && p.y <= c.height + 6) return c.catId;
        }
        return "";
    }
    // Index in the visible list a drop at (x, y) lands on, and the item id it goes in front of
    function insertIndexAt(x, y) {
        const p = tiles.contentItem.mapFromItem(root, x, y);
        for (let i = 0; i < tiles.count; i++) {
            const t = tiles.itemAtIndex(i);
            if (t && p.x < t.x + t.width / 2) return i;
        }
        return tiles.count;
    }
    function beforeIdAt(x, y) {
        const i = insertIndexAt(x, y);
        return i < tileModel.count ? tileModel.get(i).itemId : "";
    }

    // ───────────── drag state ─────────────
    // Desktop widget hovering over the sheet / tile being dragged out
    property int dropIndex: -1
    property string hoverChip: ""

    Connections {
        target: DesktopWidgets
        function onWidgetDragMoved(widgetId, window, x, y) {
            if (!root.shown || window !== QsWindow.window) return;
            root.updatePeek(x, y);
            const over = root.sheetContains(x, y);
            DesktopWidgets.dragOverGallery = over;
            root.hoverChip = over ? root.chipAt(x, y) : "";
            root.dropIndex = over && root.hoverChip === "" ? root.insertIndexAt(x, y) : -1;
        }
        function onWidgetDragReleased(widgetId, window, x, y) {
            if (!root.shown || window !== QsWindow.window) return;
            const over = root.sheetContains(x, y);
            const chip = over ? root.chipAt(x, y) : "";
            if (over) {
                if (chip === "favorites") {
                    DesktopWidgets.setFavorite(DesktopWidgets.primaryGalleryId(widgetId), true);
                    DesktopWidgets.remove(widgetId, root.beforeIdAt(x, y));
                } else {
                    DesktopWidgets.remove(widgetId, root.beforeIdAt(x, y));
                }
            }
            DesktopWidgets.dragOverGallery = false;
            root.dropIndex = -1;
            root.hoverChip = "";
        }
    }

    // ───────────── keep a ListModel in sync (smooth add/remove animations) ─────────────
    ListModel { id: tileModel }
    // id -> gallery item (kept after removal so leaving tiles can still render).
    // Objects stay out of the ListModel: it would turn nested objects into sub-models.
    property var itemCache: ({})
    function syncTiles() {
        const items = DesktopWidgets.visibleItems;
        const ids = items.map(i => i.id);
        const cache = Object.assign({}, itemCache);
        for (const it of DesktopWidgets.galleryItems) cache[it.id] = it;
        itemCache = cache;
        for (let i = tileModel.count - 1; i >= 0; i--)
            if (ids.indexOf(tileModel.get(i).itemId) === -1) tileModel.remove(i);
        for (let i = 0; i < items.length; i++) {
            let at = -1;
            for (let j = i; j < tileModel.count; j++) if (tileModel.get(j).itemId === items[i].id) { at = j; break; }
            if (at === -1) tileModel.insert(i, { itemId: items[i].id });
            else {
                if (at !== i) tileModel.move(at, i, 1);
            }
        }
    }
    Connections {
        target: DesktopWidgets
        function onVisibleItemsChanged() { root.syncTiles(); }
    }
    Component.onCompleted: syncTiles()
    onShownChanged: {
        if (shown) {
            manualHidden = false;
            tiles.contentX = 0;
            root.staggerOpen = true;
            staggerTimer.restart();
            keyCatcher.forceActiveFocus();
        }
    }
    property bool staggerOpen: false
    Timer { id: staggerTimer; interval: 900; onTriggered: root.staggerOpen = false }

    // Esc leaves edit mode
    Item {
        id: keyCatcher
        focus: root.shown
        Keys.onEscapePressed: DesktopWidgets.exitEdit()
    }

    // ───────────── the sheet ─────────────
    Item {
        id: sheet
        width: Math.min(root.width - 80, 1500)
        height: 336
        anchors.horizontalCenter: parent.horizontalCenter
        readonly property real openY: root.height - height - 26
        // follows the finger while the handle is pulled down
        property real pull: 0
        y: (root.shown && !root.collapsed ? openY : root.height + 30) + pull
        opacity: root.shown && !root.collapsed ? 1 : 0
        // Fully hidden sheet costs nothing to draw. While a tile is dragged out of it the sheet
        // must stay "visible" (just transparent): the tile's MouseArea holds the mouse grab, and
        // hiding it would cancel the drag the moment the sheet slides away.
        visible: opacity > 0 || root.draggedTileId !== ""
        Behavior on y { enabled: !handleMouse.pressed; NumberAnimation { duration: 520; easing.type: Easing.BezierSpline; easing.bezierCurve: Appearance.animationCurves.expressiveDefaultSpatial } }
        Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        readonly property bool dropTarget: DesktopWidgets.dragOverGallery && root.hoverChip === ""

        RectangularShadow {
            anchors.fill: glass
            radius: glass.radius
            blur: 40
            offset: Qt.vector2d(0, 10)
            color: Qt.rgba(0, 0, 0, 0.35)
        }

        // Frosted glass: blurred wallpaper behind the sheet + light smoky tint + fine dots
        Item {
            id: glass
            anchors.fill: parent
            property real radius: 30
            layer.enabled: true
            layer.effect: GE.OpacityMask {
                maskSource: Rectangle { width: glass.width; height: glass.height; radius: glass.radius }
            }

            ShaderEffectSource {
                id: behind
                anchors.fill: parent
                visible: false
                sourceItem: root.blurSource
                // Fixed to the open position: following sheet.y would re-blur the wallpaper
                // on every animation frame each time the sheet hides/shows during a drag.
                sourceRect: root.blurSource ? Qt.rect(sheet.x - root.blurSource.x, sheet.openY - root.blurSource.y, sheet.width, sheet.height) : Qt.rect(0, 0, 0, 0)
                live: root.shown && !root.collapsed
            }
            MultiEffect {
                anchors.fill: parent
                source: behind
                visible: root.blurSource !== null
                blurEnabled: true
                blur: 1
                blurMax: 64
                saturation: 0.25
                brightness: -0.04
            }
            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(0.17, 0.17, 0.21, 0.46)
            }
            // tiny dots
            Canvas {
                anchors.fill: parent
                opacity: 0.5
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.reset();
                    ctx.fillStyle = "rgba(255,255,255,0.07)";
                    for (let y = 3; y < height; y += 7)
                        for (let x = 3 + (Math.floor(y / 7) % 2) * 3.5; x < width; x += 7)
                            ctx.fillRect(x, y, 1, 1);
                }
                onWidthChanged: requestPaint()
            }
        }
        Rectangle {
            anchors.fill: parent
            radius: glass.radius
            color: "transparent"
            border.width: sheet.dropTarget ? 2 : 1
            border.color: sheet.dropTarget ? "#0a84ff" : Qt.rgba(1, 1, 1, 0.16)
            Behavior on border.color { ColorAnimation { duration: 150 } }
        }

        // ── handle: click or swipe down to hide the sheet ──
        MouseArea {
            id: handleMouse
            z: 5
            width: 160
            height: 20
            anchors { top: parent.top; horizontalCenter: parent.horizontalCenter }
            hoverEnabled: true
            preventStealing: true
            cursorShape: pressed ? Qt.ClosedHandCursor : Qt.PointingHandCursor
            property real startY: 0
            onPressed: (mouse) => { startY = mapToItem(root, mouse.x, mouse.y).y; }
            onPositionChanged: (mouse) => {
                if (!pressed) return;
                const d = mapToItem(root, mouse.x, mouse.y).y - startY;
                sheet.pull = d > 0 ? d : d / 4;     // rubber-band upwards
            }
            onReleased: (mouse) => {
                const d = sheet.pull;
                if (d > 50 || Math.abs(d) < 4) root.manualHidden = true;   // swipe down or click
                Qt.callLater(() => sheet.pull = 0);   // after release, so the slide is animated
            }
            onCanceled: sheet.pull = 0
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 8
                width: handleMouse.containsMouse || handleMouse.pressed ? 56 : 44
                height: 5
                radius: 2.5
                color: handleMouse.containsMouse || handleMouse.pressed ? Qt.rgba(1, 1, 1, 0.75) : Qt.rgba(1, 1, 1, 0.35)
                Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                Behavior on color { ColorAnimation { duration: 160 } }
            }
        }

        // ── header: categories + done ──
        RowLayout {
            id: header
            anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 22; rightMargin: 18; topMargin: 22 }
            spacing: 12

            Flickable {
                Layout.fillWidth: true
                Layout.preferredHeight: 34
                contentWidth: chipRow.implicitWidth
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                interactive: contentWidth > width
                Row {
                    id: chipRow
                    spacing: 6
                    Repeater {
                        id: chipRepeater
                        model: DesktopWidgets.categories
                        delegate: Rectangle {
                            id: chip
                            required property var modelData
                            required property int index
                            readonly property string catId: modelData.id
                            readonly property bool active: DesktopWidgets.filter === catId
                            readonly property bool dropHover: root.hoverChip === catId && catId === "favorites"
                            readonly property int count: DesktopWidgets.countFor(catId)
                            height: 34
                            width: chipContent.implicitWidth + 26
                            radius: 17
                            color: active ? Qt.rgba(1, 1, 1, 0.92) : chipMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.08)
                            border.width: dropHover ? 2 : 0
                            border.color: "#ffd60a"
                            scale: dropHover ? 1.1 : 1
                            Behavior on color { ColorAnimation { duration: 160 } }
                            Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                            Row {
                                id: chipContent
                                anchors.centerIn: parent
                                spacing: 6
                                MaterialSymbol {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: chip.modelData.icon
                                    iconSize: 16
                                    fill: chip.active || chip.catId === "favorites" && chip.count > 0 ? 1 : 0
                                    color: chip.active ? "#1c1c1e" : chip.catId === "favorites" ? "#ffd60a" : Qt.rgba(1, 1, 1, 0.85)
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: chip.modelData.label
                                    color: chip.active ? "#1c1c1e" : "white"
                                    font.family: Appearance.font.family.main
                                    font.pixelSize: 13
                                    font.weight: Font.DemiBold
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: chip.catId !== "all" && chip.count > 0
                                    text: chip.count
                                    color: chip.active ? Qt.rgba(0, 0, 0, 0.45) : Qt.rgba(1, 1, 1, 0.45)
                                    font.family: Appearance.font.family.main
                                    font.pixelSize: 12
                                }
                            }
                            MouseArea {
                                id: chipMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: DesktopWidgets.filter = chip.catId
                            }
                        }
                    }
                }
            }

            Text {
                id: hintText
                property bool noRoom: false
                text: noRoom ? "Нет места на столе: уберите что-нибудь" : "Перетащите виджет на рабочий стол"
                color: noRoom ? "#ff6961" : Qt.rgba(1, 1, 1, 0.5)
                font.family: Appearance.font.family.main
                font.pixelSize: 12
                font.weight: noRoom ? Font.DemiBold : Font.Normal
                visible: sheet.width > 1000 || noRoom
                Behavior on color { ColorAnimation { duration: 200 } }
                Timer { id: noRoomTimer; interval: 3500; onTriggered: hintText.noRoom = false }
                Connections {
                    target: DesktopShortcuts
                    function onNoSpace(what) { hintText.noRoom = true; noRoomTimer.restart(); }
                }
            }

            // Settings of all widgets
            Rectangle {
                Layout.preferredWidth: 34
                Layout.preferredHeight: 34
                radius: 17
                color: setMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(1, 1, 1, 0.08)
                MaterialSymbol { anchors.centerIn: parent; text: "tune"; iconSize: 18; color: "white" }
                MouseArea {
                    id: setMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { DesktopWidgets.exitEdit(); DesktopWidgets.openManager(""); }
                }
            }
            Rectangle {
                Layout.preferredHeight: 34
                Layout.preferredWidth: doneText.implicitWidth + 36
                radius: 17
                color: doneMouse.pressed ? "#0060d0" : doneMouse.containsMouse ? "#2a95ff" : "#0a84ff"
                Text {
                    id: doneText
                    anchors.centerIn: parent
                    text: "Готово"
                    color: "white"
                    font.family: Appearance.font.family.main
                    font.pixelSize: 13
                    font.weight: Font.Bold
                }
                MouseArea {
                    id: doneMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: DesktopWidgets.exitEdit()
                }
            }
        }

        // ── tiles ──
        ListView {
            id: tiles
            anchors { left: parent.left; right: parent.right; top: header.bottom; bottom: parent.bottom; topMargin: 14; bottomMargin: 14 }
            orientation: ListView.Horizontal
            leftMargin: 22
            rightMargin: 22
            spacing: 14
            clip: true
            interactive: false
            model: tileModel
            boundsBehavior: Flickable.StopAtBounds
            highlightFollowsCurrentItem: false

            // wheel / touchpad scrolls sideways
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.NoButton
                z: -1
                onWheel: (wheel) => {
                    const d = (Math.abs(wheel.angleDelta.x) > Math.abs(wheel.angleDelta.y) ? -wheel.angleDelta.x : -wheel.angleDelta.y);
                    const maxX = Math.max(-tiles.leftMargin, tiles.contentWidth - tiles.width + tiles.rightMargin);
                    tiles.contentX = Math.max(-tiles.leftMargin, Math.min(maxX, tiles.contentX + d));
                }
            }
            Behavior on contentX { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

            add: Transition {
                ParallelAnimation {
                    NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 260 }
                    NumberAnimation { property: "scale"; from: 0.7; to: 1; duration: 340; easing.type: Easing.OutBack }
                }
            }
            remove: Transition {
                ParallelAnimation {
                    NumberAnimation { property: "opacity"; to: 0; duration: 180 }
                    NumberAnimation { property: "scale"; to: 0.7; duration: 180 }
                }
            }
            displaced: Transition {
                NumberAnimation { properties: "x"; duration: 300; easing.type: Easing.OutCubic }
            }

            // empty state
            Column {
                anchors.centerIn: parent
                visible: tiles.count === 0
                spacing: 8
                MaterialSymbol {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: DesktopWidgets.filter === "favorites" ? "star" : "widgets"
                    iconSize: 40
                    color: Qt.rgba(1, 1, 1, 0.35)
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: DesktopWidgets.filter === "favorites"
                        ? "Перетащите виджет на «Избранное», чтобы он был здесь"
                        : "Все виджеты этой категории уже на рабочем столе"
                    color: Qt.rgba(1, 1, 1, 0.55)
                    font.family: Appearance.font.family.main
                    font.pixelSize: 13
                }
            }

            delegate: Item {
                id: tile
                required property int index
                required property string itemId
                readonly property var it: root.itemCache[itemId] ?? ({})
                // macOS-style size switcher (S / M / L) for widget types with several sizes
                property string chosenSize: ""
                readonly property var sizes: it?.sizes ?? []
                readonly property var eff: {
                    if (!chosenSize || sizes.length < 2) return it;
                    const d = DesktopWidgets.instanceSizes[chosenSize];
                    return Object.assign({}, it, { variant: { size: chosenSize }, w: d.w, h: d.h });
                }
                readonly property real previewH: tiles.height - 42
                readonly property real aspect: (eff?.w ?? 170) / (eff?.h ?? 170)
                width: Math.max(150, Math.min(previewH * 2.2, previewH * aspect))
                Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                height: tiles.height
                // insertion gap while a desktop widget hovers here
                readonly property bool gapBefore: root.dropIndex === index

                // staggered entrance when the sheet opens
                opacity: 1
                transform: Translate { id: tileShift; y: 0 }
                Connections {
                    target: root
                    function onStaggerOpenChanged() {
                        if (root.staggerOpen) { enterAnim.stop(); tileShift.y = 60; tile.opacity = 0; enterAnim.start(); }
                    }
                }
                SequentialAnimation {
                    id: enterAnim
                    PauseAnimation { duration: 60 + Math.min(tile.index, 10) * 40 }
                    ParallelAnimation {
                        NumberAnimation { target: tileShift; property: "y"; to: 0; duration: 460; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
                        NumberAnimation { target: tile; property: "opacity"; to: 1; duration: 260 }
                    }
                }

                Rectangle {
                    // drop marker
                    visible: tile.gapBefore
                    x: -9
                    width: 4
                    height: tile.previewH
                    radius: 2
                    color: "#0a84ff"
                }

                Rectangle {
                    id: well
                    width: parent.width
                    height: tile.previewH
                    radius: 22
                    color: tileMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.13) : Qt.rgba(1, 1, 1, 0.06)
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, tileMouse.containsMouse ? 0.18 : 0.07)
                    opacity: root.draggedTileId === tile.itemId ? 0.35 : 1
                    Behavior on color { ColorAnimation { duration: 140 } }

                    Item {
                        id: previewBox
                        anchors.fill: parent
                        anchors.margins: 14
                        clip: false
                        WidgetPreview {
                            id: preview
                            item: tile.eff
                            screenWidth: root.width
                            screenHeight: root.height
                            anchors.centerIn: parent
                            readonly property real fit: Math.min(1, previewBox.width / Math.max(1, implicitWidth), previewBox.height / Math.max(1, implicitHeight))
                            scale: fit * (tileMouse.pressed ? 0.96 : tileMouse.containsMouse ? 1.03 : 1)
                            Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        }
                    }

                    // favourite star
                    Rectangle {
                        anchors { right: parent.right; top: parent.top; margins: 8 }
                        width: 26; height: 26; radius: 13
                        readonly property bool fav: DesktopWidgets.isFavorite(tile.itemId)
                        visible: fav || tileMouse.containsMouse || starMouse.containsMouse
                        color: Qt.rgba(0, 0, 0, 0.35)
                        MaterialSymbol {
                            anchors.centerIn: parent
                            text: "star"
                            iconSize: 16
                            fill: parent.fav ? 1 : 0
                            color: parent.fav ? "#ffd60a" : "white"
                        }
                        MouseArea {
                            id: starMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: DesktopWidgets.toggleFavorite(tile.itemId)
                        }
                    }
                    // delete a removed photo frame for good
                    Rectangle {
                        visible: (!!tile.it?.photoId || !!tile.it?.instId) && (tileMouse.containsMouse || delMouse.containsMouse)
                        anchors { left: parent.left; top: parent.top; margins: 8 }
                        width: 26; height: 26; radius: 13
                        color: delMouse.containsMouse ? "#ff453a" : Qt.rgba(0, 0, 0, 0.35)
                        MaterialSymbol { anchors.centerIn: parent; text: "close"; iconSize: 16; color: "white" }
                        MouseArea {
                            id: delMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: tile.it.photoId ? DesktopWidgets.deletePhoto(tile.it.photoId) : DesktopWidgets.deleteInstance(tile.it.instId)
                        }
                    }
                }

                Column {
                    anchors { top: well.bottom; topMargin: 7; horizontalCenter: parent.horizontalCenter }
                    width: parent.width
                    spacing: 0
                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: tile.it?.title ?? ""
                        color: "white"
                        font.family: Appearance.font.family.main
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    Text {
                        visible: tile.sizes.length < 2
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: tile.it?.subtitle ?? ""
                        color: Qt.rgba(1, 1, 1, 0.55)
                        font.family: Appearance.font.family.main
                        font.pixelSize: 11
                        elide: Text.ElideRight
                    }
                    Row {
                        visible: tile.sizes.length >= 2
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 4
                        topPadding: 1
                        Repeater {
                            model: tile.sizes
                            Rectangle {
                                id: sizeDot
                                required property string modelData
                                readonly property bool sel: (tile.chosenSize || tile.sizes[0]) === modelData
                                width: 22; height: 16; radius: 8
                                color: sel ? Qt.rgba(1, 1, 1, 0.9) : sizeMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.22) : Qt.rgba(1, 1, 1, 0.1)
                                Text {
                                    anchors.centerIn: parent
                                    text: DesktopWidgets.instanceSizes[sizeDot.modelData]?.label ?? "?"
                                    color: sizeDot.sel ? "#1c1c1e" : "white"
                                    font.family: Appearance.font.family.main
                                    font.pixelSize: 10
                                    font.weight: Font.Bold
                                }
                                MouseArea {
                                    id: sizeMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: tile.chosenSize = sizeDot.modelData
                                }
                            }
                        }
                    }
                }

                MouseArea {
                    id: tileMouse
                    anchors.fill: well
                    z: -1
                    hoverEnabled: true
                    preventStealing: true
                    cursorShape: root.draggedTileId === tile.itemId ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    property real sx: 0
                    property real sy: 0
                    onPressed: (mouse) => { sx = mouse.x; sy = mouse.y; }
                    onPositionChanged: (mouse) => {
                        if (!pressed) return;
                        const g = mapToItem(root, mouse.x, mouse.y);
                        if (root.draggedTileId === "" && Math.hypot(mouse.x - sx, mouse.y - sy) > 6)
                            root.startTileDrag(tile.eff, preview, g.x, g.y);
                        if (root.draggedTileId !== "") root.moveTileDrag(g.x, g.y);
                    }
                    onReleased: (mouse) => {
                        if (root.draggedTileId === "") return;
                        const g = mapToItem(root, mouse.x, mouse.y);
                        root.finishTileDrag(g.x, g.y);
                    }
                    onCanceled: root.cancelTileDrag()
                    onClicked: {
                        if (root.draggedTileId !== "") return;
                        // click = add to a free-ish spot in the middle of the desktop
                        const w = tile.eff.w, h = tile.eff.h;
                        const c = root.canvas.mapFromItem(root, root.width / 2 - w / 2, (root.height - sheet.height - 40) / 2 - h / 2);
                        DesktopWidgets.place(tile.eff, c.x, c.y);
                    }
                }
            }
        }
    }

    // ───────────── dragging a tile out of the gallery ─────────────
    property string draggedTileId: ""
    property var draggedItem: null
    function startTileDrag(item, previewItem, x, y) {
        draggedItem = item;
        draggedTileId = item.id;
        DesktopWidgets.draggingId = item.id;
        ghost.startScale = previewItem.scale;
        ghost.cx = x;
        ghost.cy = y;
        ghost.dropAnim = false;
    }
    function moveTileDrag(x, y) {
        ghost.cx = x;
        ghost.cy = y;
        updatePeek(x, y);
        const over = sheetContains(x, y);
        hoverChip = over ? chipAt(x, y) : "";
        ghost.overSheet = over;
        if (over) {
            ghost.snapDX = 0; ghost.snapDY = 0;
            DesktopWidgets.clearDragGuide();
            return;
        }
        // real size + alignment guides on the desktop
        const w = ghostPreview.implicitWidth, h = ghostPreview.implicitHeight;
        const c = canvas.mapFromItem(root, x - w / 2, y - h / 2);
        const sg = DesktopWidgets.computeGuides("", c.x, c.y, w, h);
        ghost.snapDX = sg.x - c.x;
        ghost.snapDY = sg.y - c.y;
        DesktopWidgets.setDragGuide("", sg.x, sg.y, w, h, sg.lines);
    }
    function finishTileDrag(x, y) {
        const item = draggedItem;
        const over = sheetContains(x, y);
        const chip = over ? chipAt(x, y) : "";
        if (!over) {
            // top-left of the widget so that it stays under the pointer as the ghost showed it
            const c = canvas.mapFromItem(root, x - ghostPreview.implicitWidth / 2, y - ghostPreview.implicitHeight / 2);
            DesktopWidgets.place(item, c.x + ghost.snapDX, c.y + ghost.snapDY);
        } else if (chip === "favorites") {
            DesktopWidgets.setFavorite(item.id, true);
        } else if (chip === "") {
            // reorder inside the gallery
            const before = beforeIdAt(x, y);
            if (before !== item.id) DesktopWidgets.moveInOrder([item.id], before);
        }
        cancelTileDrag();
    }
    function cancelTileDrag() {
        DesktopWidgets.clearDragGuide();
        ghost.snapDX = 0; ghost.snapDY = 0;
        draggedTileId = "";
        draggedItem = null;
        hoverChip = "";
        ghost.overSheet = false;
        DesktopWidgets.draggingId = "";
    }

    // Small pill left at the bottom while the sheet is hidden during a drag
    Item {
        id: pill
        z: 60
        width: pillRow.implicitWidth + 40
        height: 40
        x: (root.width - width) / 2
        readonly property real restY: root.height - height - 22
        readonly property bool on: root.shown && root.collapsed
        y: on ? restY : root.height + 10
        opacity: on ? 1 : 0
        scale: on ? 1 : 0.8
        visible: opacity > 0
        Behavior on y { NumberAnimation { duration: 380; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 220 } }
        Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.OutBack } }

        MouseArea {
            id: pillMouse
            z: 2
            anchors.fill: parent
            anchors.margins: -8
            enabled: !root.dragging
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.manualHidden = false
            property real sy: 0
            onPressed: (mouse) => sy = mouse.y
            onPositionChanged: (mouse) => { if (pressed && sy - mouse.y > 20) root.manualHidden = false; }
        }

        RectangularShadow {
            anchors.fill: parent
            radius: height / 2
            blur: 24
            offset: Qt.vector2d(0, 6)
            color: Qt.rgba(0, 0, 0, 0.35)
        }
        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: pillMouse.containsMouse ? Qt.rgba(0.24, 0.24, 0.29, 0.9) : Qt.rgba(0.17, 0.17, 0.21, 0.82)
            Behavior on color { ColorAnimation { duration: 150 } }
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.16)
        }
        Row {
            id: pillRow
            anchors.centerIn: parent
            spacing: 6
            MaterialSymbol {
                anchors.verticalCenter: parent.verticalCenter
                text: "keyboard_arrow_up"
                iconSize: 18
                color: Qt.rgba(1, 1, 1, 0.85)
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: !root.dragging ? "Виджеты" : DesktopWidgets.desktopDragging ? "Сюда — убрать" : "Вернуть в галерею"
                color: "white"
                font.family: Appearance.font.family.main
                font.pixelSize: 13
                font.weight: Font.DemiBold
            }
        }
    }

    Item {
        id: ghost
        z: 100
        visible: root.draggedTileId !== ""
        property real cx: 0
        property real cy: 0
        property real startScale: 0.5
        property bool overSheet: true
        property bool dropAnim: false
        property real snapDX: 0
        property real snapDY: 0
        x: cx - width / 2 + (overSheet ? 0 : snapDX)
        y: cy - height / 2 + (overSheet ? 0 : snapDY)
        width: ghostPreview.implicitWidth
        height: ghostPreview.implicitHeight
        scale: overSheet ? startScale : 1
        opacity: 0.95
        Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
        WidgetPreview {
            id: ghostPreview
            anchors.centerIn: parent
            item: root.draggedItem ?? ({})
            screenWidth: root.width
            screenHeight: root.height
        }
    }
}
