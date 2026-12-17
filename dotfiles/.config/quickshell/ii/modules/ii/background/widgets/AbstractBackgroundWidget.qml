import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets.widgetCanvas

AbstractWidget {
    id: root

    required property string configEntryName
    required property int screenWidth
    required property int screenHeight
    required property int scaledScreenWidth
    required property int scaledScreenHeight
    required property real wallpaperScale
    property bool visibleWhenLocked: false
    property var configEntry: Config.options.background.widgets[configEntryName]
    // Id used by the widget gallery / edit mode ("clock", "photo_<id>", ...)
    property string widgetId: configEntryName
    // Rendered inside a gallery tile: no input, no desktop reservation, no placement process
    property bool previewMode: false
    property string placementStrategy: configEntry?.placementStrategy ?? "free"

    // While dragging in edit mode the position lives here and is saved on release
    property bool dragOverride: false
    property real dragPosX: 0
    property real dragPosY: 0
    property real targetX: dragOverride ? dragPosX : Math.max(0, Math.min(configEntry?.x ?? 0, scaledScreenWidth - width))
    property real targetY: dragOverride ? dragPosY : Math.max(0, Math.min(configEntry?.y ?? 0, scaledScreenHeight - height))
    x: targetX
    y: targetY
    animateXPos: !dragOverride && !previewMode
    animateYPos: !dragOverride && !previewMode
    enabled: !previewMode
    visible: opacity > 0
    // While another widget is dragged in edit mode, step back so the gallery stays readable
    opacity: (GlobalStates.screenLocked && !visibleWhenLocked) ? 0
        : (DesktopWidgets.desktopDragging && editActive && !dragOverride) ? 0.3 : 1
    Behavior on opacity {
        animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
    }

    // ---- Edit mode ----
    readonly property string screenName: QsWindow.window?.screen?.name ?? ""
    readonly property bool editActive: DesktopWidgets.editMode && !previewMode && !GlobalStates.screenLocked
        && (DesktopWidgets.editScreen === "" || DesktopWidgets.editScreen === screenName)
    readonly property bool beingDragged: dragOverride
    readonly property bool overGallery: beingDragged && DesktopWidgets.dragOverGallery
    scale: overGallery ? 0.6 : beingDragged ? 1.04 : 1
    Behavior on scale {
        animation: Appearance.animation.elementResize.numberAnimation.createObject(this)
    }
    z: beingDragged ? 100 : 0

    // Widgets only move in edit mode ("Настроить виджеты")
    draggable: false
    drag.target: null

    // Right click opens the widget menu instead of falling through to the desktop menu
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    pressAndHoldInterval: 650

    function requestMenu(mouse, item) {
        const p = item.mapToItem(null, mouse.x, mouse.y);
        GlobalStates.backgroundWidgetMenuRequested(root.widgetId, QsWindow.window, p.x, p.y);
    }

    onPressed: (mouse) => {
        if (mouse.button === Qt.RightButton) {
            requestMenu(mouse, root);
            mouse.accepted = true;
            return;
        }
    }
    // Long press anywhere on a widget enters the widget edit mode
    onPressAndHold: (mouse) => {
        if (mouse.button === Qt.LeftButton && !DesktopWidgets.editMode)
            DesktopWidgets.enterEdit(root.screenName);
    }

    // Covers the widget in edit mode: drag to move, drop on the gallery to remove
    MouseArea {
        id: editOverlay
        anchors.fill: parent
        z: 1000
        visible: root.editActive
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        hoverEnabled: true
        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        property real startPX: 0
        property real startPY: 0
        property real startX: 0
        property real startY: 0

        onPressed: (mouse) => {
            if (mouse.button === Qt.RightButton) {
                root.requestMenu(mouse, editOverlay);
                return;
            }
            const p = mapToItem(root.parent, mouse.x, mouse.y);
            startPX = p.x; startPY = p.y;
            startX = root.x; startY = root.y;
            root.dragPosX = root.x;
            root.dragPosY = root.y;
            root.dragOverride = true;
            DesktopWidgets.draggingId = root.widgetId;
            DesktopWidgets.desktopDragging = true;
        }
        onPositionChanged: (mouse) => {
            if (!root.dragOverride) return;
            const p = mapToItem(root.parent, mouse.x, mouse.y);
            root.dragPosX = Math.max(-root.width / 2, Math.min(startX + p.x - startPX, root.scaledScreenWidth - root.width / 2));
            root.dragPosY = Math.max(0, Math.min(startY + p.y - startPY, root.scaledScreenHeight - root.height / 2));
            if (DesktopWidgets.dragOverGallery) {
                DesktopWidgets.clearDragGuide();
            } else {
                // snap to other widgets' edges/centres and show guide lines
                const sg = DesktopWidgets.computeGuides(root.widgetId, root.dragPosX, root.dragPosY, root.width, root.height);
                root.dragPosX = sg.x;
                root.dragPosY = sg.y;
                DesktopWidgets.setDragGuide(root.widgetId, sg.x, sg.y, root.width, root.height, sg.lines);
            }
            const g = mapToItem(null, mouse.x, mouse.y);
            DesktopWidgets.widgetDragMoved(root.widgetId, QsWindow.window, g.x, g.y);
        }
        onReleased: (mouse) => {
            if (!root.dragOverride) return;
            const g = mapToItem(null, mouse.x, mouse.y);
            DesktopWidgets.widgetDragReleased(root.widgetId, QsWindow.window, g.x, g.y);
            if (DesktopWidgets.isOnDesktop(root.widgetId)) {
                const nx = Math.max(0, Math.min(root.dragPosX, root.scaledScreenWidth - root.width));
                const ny = Math.max(0, Math.min(root.dragPosY, root.scaledScreenHeight - root.height));
                const used = DesktopWidgets.commitPosition(root.widgetId, nx, ny);
                if (used) {
                    root.dragPosX = used.x;
                    root.dragPosY = used.y;
                }
            }
            root.dragOverride = false;
            DesktopWidgets.draggingId = "";
            DesktopWidgets.desktopDragging = false;
            DesktopWidgets.clearDragGuide();
        }
        onCanceled: {
            DesktopWidgets.clearDragGuide();
            root.dragOverride = false;
            DesktopWidgets.draggingId = "";
            DesktopWidgets.desktopDragging = false;
            DesktopWidgets.dragOverGallery = false;
        }
    }

    // macOS-like "remove" badge in the top-left corner
    Rectangle {
        id: removeBadge
        z: 1001
        visible: opacity > 0
        opacity: root.editActive && !root.beingDragged ? 1 : 0
        scale: root.editActive ? 1 : 0.4
        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
        x: -width / 3
        y: -height / 3
        width: 24
        height: 24
        radius: 12
        color: removeMouse.containsMouse ? "#5a5a60" : "#3c3c42"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.25)
        Rectangle {
            anchors.centerIn: parent
            width: 10
            height: 2
            radius: 1
            color: "white"
        }
        MouseArea {
            id: removeMouse
            anchors.fill: parent
            anchors.margins: -4
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: DesktopWidgets.remove(root.widgetId)
        }
    }

    // ---- Reserve space in the desktop icon grid ----
    // The widget keeps its pixel size; DesktopShortcuts turns the rect into grid cells
    // for the current icon size. Reported only when not being dragged, so icons move
    // out of the way once the widget is dropped.
    property bool reservesDesktopSpace: !previewMode
    function reportDesktopRect() {
        if (!reservesDesktopSpace || pressed || dragOverride || width <= 0 || height <= 0) return;
        const screenName = QsWindow.window?.screen?.name ?? "";
        if (screenName !== "" && !DesktopShortcuts.isScreenActive(screenName)) return;
        DesktopShortcuts.reportWidgetRect(widgetId, x, y, width, height);
    }
    Timer {
        id: reportTimer
        interval: 250
        onTriggered: root.reportDesktopRect()
    }
    onXChanged: reportTimer.restart()
    onYChanged: reportTimer.restart()
    onWidthChanged: reportTimer.restart()
    onHeightChanged: reportTimer.restart()
    onPressedChanged: if (!pressed) reportTimer.restart()
    onDragOverrideChanged: if (!dragOverride) reportTimer.restart()
    Component.onCompleted: reportTimer.restart()

    property bool needsColText: false
    property color dominantColor: Appearance.colors.colPrimary
    property bool dominantColorIsDark: dominantColor.hslLightness < 0.5
    property color colText: {
        const onNormalBackground = (GlobalStates.screenLocked && Config.options.lock.blur.enable)
        const adaptiveColor = ColorUtils.colorWithLightness(Appearance.colors.colPrimary, (dominantColorIsDark ? 0.8 : 0.12))
        return onNormalBackground ? Appearance.colors.colOnLayer0 : adaptiveColor;
    }

    property bool wallpaperIsVideo: Config.options.background.wallpaperPath.endsWith(".mp4") || Config.options.background.wallpaperPath.endsWith(".webm") || Config.options.background.wallpaperPath.endsWith(".mkv") || Config.options.background.wallpaperPath.endsWith(".avi") || Config.options.background.wallpaperPath.endsWith(".mov")
    property string wallpaperPath: wallpaperIsVideo ? Config.options.background.thumbnailPath : Config.options.background.wallpaperPath
    
    onWallpaperPathChanged: refreshPlacementIfNeeded()
    onPlacementStrategyChanged: refreshPlacementIfNeeded()
    Connections {
        target: Config
        function onReadyChanged() { refreshPlacementIfNeeded() }
    }
    function refreshPlacementIfNeeded() {
        if (!Config.ready || root.previewMode) return;
        if (root.placementStrategy === "free" && !root.needsColText) return;
        leastBusyRegionProc.wallpaperPath = root.wallpaperPath;
        leastBusyRegionProc.running = false;
        leastBusyRegionProc.running = true;
    }
    Process {
        id: leastBusyRegionProc
        property string wallpaperPath: root.wallpaperPath
        // TODO: make these less arbitrary
        property int contentWidth: 300
        property int contentHeight: 300
        property int horizontalPadding: 200
        property int verticalPadding: 200
        command: [Quickshell.shellPath("scripts/images/least-busy-region-venv.sh") // Comments to force the formatter to break lines
            , "--screen-width", Math.round(root.scaledScreenWidth) //
            , "--screen-height", Math.round(root.scaledScreenHeight) //
            , "--width", contentWidth //
            , "--height", contentHeight //
            , "--horizontal-padding", horizontalPadding //
            , "--vertical-padding", verticalPadding //
            , wallpaperPath //
            , ...(root.placementStrategy === "mostBusy" ? ["--busiest"] : [])
            // "--visual-output",
        ]
        stdout: StdioCollector {
            id: leastBusyRegionOutputCollector
            onStreamFinished: {
                const output = leastBusyRegionOutputCollector.text;
                // console.log("[Background] Least busy region output:", output)
                if (output.length === 0) return;
                const parsedContent = JSON.parse(output);
                root.dominantColor = parsedContent.dominant_color || Appearance.colors.colPrimary;
                if (root.placementStrategy === "free") return;
                root.targetX = parsedContent.center_x * root.wallpaperScale - root.width / 2;
                root.targetY  = parsedContent.center_y * root.wallpaperScale - root.height / 2;
            }
        }
    }
}

