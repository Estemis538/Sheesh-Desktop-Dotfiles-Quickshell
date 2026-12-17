pragma ComponentBehavior: Bound

import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.widgets.widgetCanvas
import qs.modules.common.functions as CF
import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import QtMultimedia

import qs.modules.ii.background.widgets
import qs.modules.ii.background.widgets.clock
import qs.modules.ii.background.widgets.weather
import qs.modules.ii.background.widgets.music
import qs.modules.ii.background.widgets.musicWaves
import qs.modules.ii.background.widgets.hub
import qs.modules.ii.background.widgets.obsidianNotes
import qs.modules.ii.background.widgets.screenTime
import qs.modules.ii.background.widgets.squareClock
import qs.modules.ii.background.widgets.weatherCard
import qs.modules.ii.background.widgets.photo
import qs.modules.ii.background.widgets.mac

Variants {
    id: root
    model: Quickshell.screens

    PanelWindow {
        id: bgRoot

        required property var modelData

        // Hide when fullscreen
        property list<HyprlandWorkspace> workspacesForMonitor: Hyprland.workspaces.values.filter(workspace => workspace.monitor && workspace.monitor.name == monitor.name)
        property var activeWorkspaceWithFullscreen: workspacesForMonitor.filter(workspace => ((workspace.toplevels.values.filter(window => window.wayland?.fullscreen)[0] != undefined) && workspace.active))[0]
        visible: GlobalStates.screenLocked || editHere || (!(activeWorkspaceWithFullscreen != undefined)) || !Config?.options.background.hideWhenFullscreen

        // Widget edit mode ("Настроить виджеты") on this screen: the desktop is raised above
        // windows so widgets can be arranged and the gallery sheet is shown.
        readonly property bool editHere: DesktopWidgets.editMode && DesktopWidgets.editScreen === modelData.name && !GlobalStates.screenLocked
        Connections {
            target: GlobalStates
            function onScreenLockedChanged() { if (GlobalStates.screenLocked) DesktopWidgets.exitEdit(); }
        }
        function shownOnWorkspace(c) {
            if (!c || !c.enable) return false;
            if (c.allWorkspaces === undefined || c.allWorkspaces) return true;
            const activeWs = bgRoot.monitor.activeWorkspace?.id;
            if (activeWs === undefined) return false;
            const wsList = (c.workspaces || "").split(",").map(s => parseInt(s.trim())).filter(n => !isNaN(n));
            return wsList.indexOf(activeWs) !== -1;
        }

        // Workspaces
        property HyprlandMonitor monitor: Hyprland.monitorFor(modelData)
        property list<var> relevantWindows: HyprlandData.windowList.filter(win => win.monitor == monitor?.id && win.workspace.id >= 0).sort((a, b) => a.workspace.id - b.workspace.id)
        property int firstWorkspaceId: relevantWindows[0]?.workspace.id || 1
        property int lastWorkspaceId: relevantWindows[relevantWindows.length - 1]?.workspace.id || 10
        property int workspaceChunkSize: Config?.options.bar.workspaces.shown ?? 10
        property int totalWorkspaces: Math.ceil(lastWorkspaceId / workspaceChunkSize) * workspaceChunkSize
        // Wallpaper
        property bool wallpaperIsVideo: Config.options.background.wallpaperPath.endsWith(".mp4") || Config.options.background.wallpaperPath.endsWith(".webm") || Config.options.background.wallpaperPath.endsWith(".mkv") || Config.options.background.wallpaperPath.endsWith(".avi") || Config.options.background.wallpaperPath.endsWith(".mov")
        property string wallpaperPath: Config.options.background.wallpaperPath
        property bool wallpaperSafetyTriggered: {
            const enabled = Config.options.workSafety.enable.wallpaper;
            const sensitiveWallpaper = (CF.StringUtils.stringListContainsSubstring(wallpaperPath.toLowerCase(), Config.options.workSafety.triggerCondition.fileKeywords));
            const sensitiveNetwork = (CF.StringUtils.stringListContainsSubstring(Network.networkName.toLowerCase(), Config.options.workSafety.triggerCondition.networkNameKeywords));
            return enabled && sensitiveWallpaper && sensitiveNetwork;
        }
        readonly property real parallaxRation: Config.options.background.parallax.workspaceZoom
        property real minSuitableScale: 1 // Some reasonable init, to be updated
        property real effectiveWallpaperScale: wallpaperIsVideo ? parallaxRation : (minSuitableScale * parallaxRation)
        property int wallpaperWidth: modelData.width // Some reasonable init value, to be updated
        property int wallpaperHeight: modelData.height // Some reasonable init value, to be updated
        property real scaledWallpaperWidth: wallpaperIsVideo ? (screen.width * effectiveWallpaperScale) : (wallpaperWidth * effectiveWallpaperScale)
        property real scaledWallpaperHeight: wallpaperIsVideo ? (screen.height * effectiveWallpaperScale) : (wallpaperHeight * effectiveWallpaperScale)
        property real parallaxTotalPixelsX: Math.max(0, scaledWallpaperWidth - screen.width)
        property real parallaxTotalPixelsY: Math.max(0, scaledWallpaperHeight - screen.height)
        readonly property bool verticalParallax: (Config.options.background.parallax.autoVertical && wallpaperHeight > wallpaperWidth) || Config.options.background.parallax.vertical
        // Colors
        property bool shouldBlur: (GlobalStates.screenLocked && Config.options.lock.blur.enable)
        property color dominantColor: Appearance.colors.colPrimary // Default, to be changed
        property bool dominantColorIsDark: dominantColor.hslLightness < 0.5
        property color colText: {
            if (wallpaperSafetyTriggered)
                return CF.ColorUtils.mix(Appearance.colors.colOnLayer0, Appearance.colors.colPrimary, 0.75);
            return (GlobalStates.screenLocked && shouldBlur) ? Appearance.colors.colOnLayer0 : CF.ColorUtils.colorWithLightness(Appearance.colors.colPrimary, (dominantColorIsDark ? 0.8 : 0.12));
        }
        Behavior on colText {
            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
        }

        // Layer props
        screen: modelData
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: ((GlobalStates.screenLocked && !scaleAnim.running) || editHere) ? WlrLayer.Overlay : WlrLayer.Bottom
        // WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.namespace: "quickshell:background"
        // On-demand keyboard focus lets desktop icons take Enter/Delete/F2/Ctrl+A after a click.
        WlrLayershell.keyboardFocus: editHere ? WlrKeyboardFocus.Exclusive
            : (shortcutsGrid.visible && shortcutsGrid.active && !GlobalStates.screenLocked)
            ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: {
            if (!bgRoot.wallpaperSafetyTriggered)
                return "transparent";
            return CF.ColorUtils.mix(Appearance.colors.colLayer0, Appearance.colors.colPrimary, 0.75);
        }
        Behavior on color {
            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
        }

        onWallpaperPathChanged: {
            if (!bgRoot.wallpaperIsVideo) {
                bgRoot.updateZoomScale();
            }
            // Clock position gets updated after zoom scale is updated
        }

        // Wallpaper zoom scale
        function updateZoomScale() {
            getWallpaperSizeProc.path = bgRoot.wallpaperPath;
            getWallpaperSizeProc.running = true;
        }
        Process {
            id: getWallpaperSizeProc
            property string path: bgRoot.wallpaperPath
            command: ["magick", "identify", "-format", "%w %h", path]
            stdout: StdioCollector {
                id: wallpaperSizeOutputCollector
                onStreamFinished: {
                    const output = wallpaperSizeOutputCollector.text.trim();
                    const parts = output.split(" ").map(Number);
                    const width = parts[0];
                    const height = parts[1];
                    if (!width || !height || isNaN(width) || isNaN(height)) return; // skip bad output (e.g. videos)
                    const [screenWidth, screenHeight] = [bgRoot.screen.width, bgRoot.screen.height];
                    bgRoot.wallpaperWidth = width;
                    bgRoot.wallpaperHeight = height;

                    // Perfect image; scale = 1
                    // Small picture; scale > 1; will zoom in the picture
                    // Big picture; scale < 1; will zoom out the picture
                    // Choose max number so every side will fit
                    bgRoot.minSuitableScale = Math.max(screenWidth / width, screenHeight / height);
                }
            }
        }

        Item {
            anchors.fill: parent

            // Wallpaper
            Item {
                id: wallpaper

                property int workspaceIndex: (bgRoot.monitor.activeWorkspace?.id ?? 1) - 1
                property real middleFraction: {
                    if (bgRoot.totalWorkspaces <= 1) {
                        return 0.5;
                    }
                    return Math.max(0, Math.min(1, (bgRoot.activeWorkspaceWithFullscreen?.id || Hyprland.activeWorkspace.id - 1) / (bgRoot.totalWorkspaces - 1)));
                }
                property real fraction: {
                    // 0 - start of the picture
                    // 1 - end of the picture
                    if (bgRoot.totalWorkspaces <= 1) {
                        return middleFraction;
                    }
                    return Math.max(0, Math.min(1, workspaceIndex / (bgRoot.totalWorkspaces - 1)));
                }

                property real usedFractionX: {
                    let usedFraction = middleFraction;
                    if (Config.options.background.parallax.enableWorkspace && !bgRoot.verticalParallax) {
                        usedFraction = fraction;
                    }
                    if (Config.options.background.parallax.enableSidebar) {
                        let sidebarFraction = bgRoot.parallaxRation / bgRoot.workspaceChunkSize / 2;
                        usedFraction += (sidebarFraction * GlobalStates.sidebarRightOpen - sidebarFraction * GlobalStates.sidebarLeftOpen);
                    }
                    return Math.max(0, Math.min(1, usedFraction));
                }
                property real usedFractionY: {
                    let usedFraction = middleFraction;
                    if (Config.options.background.parallax.enableWorkspace && bgRoot.verticalParallax) {
                        usedFraction = fraction;
                    }
                    return Math.max(0, Math.min(1, usedFraction));
                }

                x: bgRoot.screen.width > width ? (bgRoot.screen.width - width) / 2 : - bgRoot.parallaxTotalPixelsX * usedFractionX
                y: bgRoot.screen.height > height ? (bgRoot.screen.height - height) / 2 : - bgRoot.parallaxTotalPixelsY * usedFractionY

                Behavior on x {
                    NumberAnimation {
                        duration: 600
                        easing.type: Easing.OutCubic
                    }
                }
                Behavior on y {
                    NumberAnimation {
                        duration: 600
                        easing.type: Easing.OutCubic
                    }
                }
                width: bgRoot.scaledWallpaperWidth
                height: bgRoot.scaledWallpaperHeight

                StyledImage {
                    anchors.fill: parent
                    visible: !bgRoot.wallpaperIsVideo
                    source: bgRoot.wallpaperSafetyTriggered || bgRoot.wallpaperIsVideo ? "" : bgRoot.wallpaperPath
                    fillMode: Image.PreserveAspectCrop
                }

                MediaPlayer {
                    id: player
                    source: (bgRoot.wallpaperSafetyTriggered || !bgRoot.wallpaperIsVideo) ? "" : bgRoot.wallpaperPath
                    audioOutput: null
                    videoOutput: videoOut
                    loops: MediaPlayer.Infinite

                    onSourceChanged: {
                        if (source !== "") {
                            play();
                        }
                    }
                    onPlaybackStateChanged: {
                        if (playbackState === MediaPlayer.StoppedState && source !== "") {
                            play();
                        }
                    }
                    Component.onCompleted: {
                        if (source !== "") {
                            play();
                        }
                    }
                }

                VideoOutput {
                    id: videoOut
                    anchors.fill: parent
                    visible: bgRoot.wallpaperIsVideo
                    fillMode: VideoOutput.PreserveAspectCrop
                }
            }

            // Depth effect: clock between the photo and its cut-out subject
            DepthEffectLayer {
                id: depthLayer
                anchors.fill: parent
                wallpaperItem: wallpaper
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.RightButton
                onClicked: (mouse) => {
                    contextMenu.x = mouse.x
                    contextMenu.y = mouse.y
                    contextMenu.open()
                }
            }

            Loader {
                id: blurLoader
                active: Config.options.lock.blur.enable && (GlobalStates.screenLocked || scaleAnim.running)
                anchors.fill: wallpaper
                scale: GlobalStates.screenLocked ? Config.options.lock.blur.extraZoom : 1
                Behavior on scale {
                    NumberAnimation {
                        id: scaleAnim
                        duration: 400
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.animationCurves.expressiveDefaultSpatial
                    }
                }
                sourceComponent: GaussianBlur {
                    source: wallpaper
                    radius: GlobalStates.screenLocked ? Config.options.lock.blur.radius : 0
                    samples: radius * 2 + 1

                    Rectangle {
                        opacity: GlobalStates.screenLocked ? 1 : 0
                        anchors.fill: parent
                        color: CF.ColorUtils.transparentize(Appearance.colors.colLayer0, 0.7)
                    }
                }
            }

            DesktopIconLayer {
                id: shortcutsGrid
                anchors.fill: parent
                focus: true
                screenName: bgRoot.modelData.name
                reserved: HyprlandData.monitors.find(m => m.name === bgRoot.modelData.name)?.reserved ?? [0, 0, 0, 0]
                opacity: (GlobalStates.screenLocked || !DesktopShortcuts.showShortcuts || Config.options.background.hideDesktop) ? 0 : 1
                visible: opacity > 0
                enabled: !GlobalStates.screenLocked && !bgRoot.editHere
                Behavior on opacity { NumberAnimation { duration: 200 } }
                onDesktopMenuRequested: (x, y) => {
                    contextMenu.x = x
                    contextMenu.y = y
                    contextMenu.open()
                }
                onGroupOpenRequested: (gid, x, y) => groupPopup.open(gid)
                onIconMenuRequested: (ids, x, y) => {
                    shortcutMenu.targetIds = ids
                    shortcutMenu.openAt(x, y, shortcutsGrid)
                }
            }

            ShortcutContextMenu {
                id: shortcutMenu
                iconLayer: shortcutsGrid
            }

            AppGroupPopup {
                id: groupPopup
                iconLayer: shortcutsGrid
            }

            // Edit mode: dim the desktop a little; a click on empty space finishes editing
            Rectangle {
                anchors.fill: parent
                color: "black"
                opacity: bgRoot.editHere ? 0.18 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                MouseArea {
                    anchors.fill: parent
                    enabled: bgRoot.editHere
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: DesktopWidgets.exitEdit()
                }
            }

            WidgetCanvas {
                id: widgetCanvas
                // a widget dragged towards the gallery is drawn above it
                z: DesktopWidgets.desktopDragging && bgRoot.editHere ? 60 : 0
                // "Скрыть всё" in the desktop menu: widgets disappear together with their hitboxes
                opacity: (Config.options.background.hideDesktop && !bgRoot.editHere) ? 0 : 1
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: 200 } }
                // The canvas spans the whole screen above the desktop icons: it must not
                // swallow clicks itself, only its widgets (children) take input.
                acceptedButtons: Qt.NoButton
                width: parent.width
                height: parent.height
                readonly property real parallaxFactor: {
                    var f = Config.options.background.parallax.widgetsFactor;
                    return f / bgRoot.parallaxRation;
                }
                readonly property real baseWallpaperOffsetX: (bgRoot.screen.width - wallpaper.width) / 2
                readonly property real baseWallpaperOffsetY: (bgRoot.screen.height - wallpaper.height) / 2
                readonly property real wallpaperTotalOffsetX: wallpaper.x - baseWallpaperOffsetX
                readonly property real wallpaperTotalOffsetY: wallpaper.y - baseWallpaperOffsetY
                readonly property bool locked: GlobalStates.screenLocked
                x: wallpaperTotalOffsetX * parallaxFactor * !locked
                y: wallpaperTotalOffsetY * parallaxFactor * !locked

                transitions: Transition {
                    PropertyAnimation {
                        properties: "width,height"
                        duration: Appearance.animation.elementMove.duration
                        easing.type: Appearance.animation.elementMove.type
                        easing.bezierCurve: Appearance.animation.elementMove.bezierCurve
                    }
                    AnchorAnimation {
                        duration: Appearance.animation.elementMove.duration
                        easing.type: Appearance.animation.elementMove.type
                        easing.bezierCurve: Appearance.animation.elementMove.bezierCurve
                    }
                }

                FadeLoader {
                    shown: bgRoot.shownOnWorkspace(Config.options.background.widgets.squareClock)
                    sourceComponent: SquareClockWidget {
                        screenWidth: bgRoot.screen.width
                        screenHeight: bgRoot.screen.height
                        scaledScreenWidth: bgRoot.screen.width
                        scaledScreenHeight: bgRoot.screen.height
                        wallpaperScale: 1
                    }
                }

                FadeLoader {
                    shown: bgRoot.shownOnWorkspace(Config.options.background.widgets.weatherCard)
                    sourceComponent: WeatherCardWidget {
                        screenWidth: bgRoot.screen.width
                        screenHeight: bgRoot.screen.height
                        scaledScreenWidth: bgRoot.screen.width
                        scaledScreenHeight: bgRoot.screen.height
                        wallpaperScale: 1
                    }
                }

                // Photo frames: a ListModel keyed by id so frames are not rebuilt on every edit
                ListModel { id: photoModel }
                function syncPhotos() {
                    const ids = DesktopWidgets.photos.map(p => p.id);
                    for (let i = photoModel.count - 1; i >= 0; i--)
                        if (ids.indexOf(photoModel.get(i).pid) === -1) photoModel.remove(i);
                    for (const id of ids) {
                        let found = false;
                        for (let i = 0; i < photoModel.count; i++) if (photoModel.get(i).pid === id) { found = true; break; }
                        if (!found) photoModel.append({ pid: id });
                    }
                }
                Connections {
                    target: DesktopWidgets
                    function onPhotosChanged() { widgetCanvas.syncPhotos(); }
                }
                Component.onCompleted: { syncPhotos(); syncInstances(); }
                Repeater {
                    model: photoModel
                    delegate: FadeLoader {
                        id: photoDelegate
                        required property string pid
                        shown: bgRoot.shownOnWorkspace(DesktopWidgets.photoById(pid))
                        sourceComponent: PhotoWidget {
                            photoId: photoDelegate.pid
                            screenWidth: bgRoot.screen.width
                            screenHeight: bgRoot.screen.height
                            scaledScreenWidth: bgRoot.screen.width
                            scaledScreenHeight: bgRoot.screen.height
                            wallpaperScale: 1
                        }
                    }
                }

                // macOS-like widgets (instances), keyed by id like the photo frames
                ListModel { id: instModel }
                function syncInstances() {
                    const ids = DesktopWidgets.instances.map(p => p.id);
                    for (let i = instModel.count - 1; i >= 0; i--)
                        if (ids.indexOf(instModel.get(i).iid) === -1) instModel.remove(i);
                    for (const id of ids) {
                        let found = false;
                        for (let i = 0; i < instModel.count; i++) if (instModel.get(i).iid === id) { found = true; break; }
                        if (!found) instModel.append({ iid: id });
                    }
                }
                Connections {
                    target: DesktopWidgets
                    function onInstancesChanged() { widgetCanvas.syncInstances(); }
                }
                Repeater {
                    model: instModel
                    delegate: FadeLoader {
                        id: instDelegate
                        required property string iid
                        shown: bgRoot.shownOnWorkspace(DesktopWidgets.instanceById(iid))
                        sourceComponent: InstanceWidget {
                            instId: instDelegate.iid
                            screenWidth: bgRoot.screen.width
                            screenHeight: bgRoot.screen.height
                            scaledScreenWidth: bgRoot.screen.width
                            scaledScreenHeight: bgRoot.screen.height
                            wallpaperScale: 1
                        }
                    }
                }

                FadeLoader {
                    shown: bgRoot.shownOnWorkspace(Config.options.background.widgets.weather)
                    sourceComponent: WeatherWidget {
                        screenWidth: bgRoot.screen.width
                        screenHeight: bgRoot.screen.height
                        scaledScreenWidth: bgRoot.screen.width
                        scaledScreenHeight: bgRoot.screen.height
                        wallpaperScale: 1
                    }
                }

                FadeLoader {
                    shown: bgRoot.shownOnWorkspace(Config.options.background.widgets.clock)
                    sourceComponent: ClockWidget {
                        screenWidth: bgRoot.screen.width
                        screenHeight: bgRoot.screen.height
                        scaledScreenWidth: bgRoot.screen.width
                        scaledScreenHeight: bgRoot.screen.height
                        wallpaperScale: 1
                        wallpaperSafetyTriggered: bgRoot.wallpaperSafetyTriggered
                    }
                }

                FadeLoader {
                    shown: bgRoot.shownOnWorkspace(Config.options.background.widgets.music)
                    sourceComponent: MusicWidget {
                        screenWidth: bgRoot.screen.width
                        screenHeight: bgRoot.screen.height
                        scaledScreenWidth: bgRoot.screen.width
                        scaledScreenHeight: bgRoot.screen.height
                        wallpaperScale: 1
                    }
                }

                FadeLoader {
                    shown: bgRoot.shownOnWorkspace(Config.options.background.widgets.musicWaves)
                    sourceComponent: MusicWavesWidget {
                        pinOffsetX: -widgetCanvas.x
                        pinOffsetY: -widgetCanvas.y
                        screenWidth: bgRoot.screen.width
                        screenHeight: bgRoot.screen.height
                        scaledScreenWidth: bgRoot.screen.width
                        scaledScreenHeight: bgRoot.screen.height
                        wallpaperScale: 1
                    }
                }

                FadeLoader {
                    shown: bgRoot.shownOnWorkspace(Config.options.background.widgets.obsidianNotes)
                    sourceComponent: ObsidianNotesWidget {
                        screenWidth: bgRoot.screen.width
                        screenHeight: bgRoot.screen.height
                        scaledScreenWidth: bgRoot.screen.width
                        scaledScreenHeight: bgRoot.screen.height
                        wallpaperScale: 1
                    }
                }

                FadeLoader {
                    shown: bgRoot.shownOnWorkspace(Config.options.background.widgets.screenTime)
                    sourceComponent: ScreenTimeWidget {
                        screenWidth: bgRoot.screen.width
                        screenHeight: bgRoot.screen.height
                        scaledScreenWidth: bgRoot.screen.width
                        scaledScreenHeight: bgRoot.screen.height
                        wallpaperScale: 1
                    }
                }

                FadeLoader {
                    shown: bgRoot.shownOnWorkspace(Config.options.background.widgets.desktopHub)
                    sourceComponent: DesktopHubWidget {
                        screenWidth: bgRoot.screen.width
                        screenHeight: bgRoot.screen.height
                        scaledScreenWidth: bgRoot.screen.width
                        scaledScreenHeight: bgRoot.screen.height
                        wallpaperScale: 1
                    }
                }
            }



            DepthEffectEditor {
                anchors.fill: parent
                depthLayer: depthLayer
            }

            // Edit mode: dims the desktop and slides the widget gallery up
            WidgetGallery {
                id: widgetGallery
                anchors.fill: parent
                z: 50
                screenName: bgRoot.modelData.name
                canvas: widgetCanvas
                blurSource: wallpaper
            }

            // alignment lines + real-size outline while a widget is dragged
            WidgetGuideOverlay {
                z: 150
                x: widgetCanvas.x
                y: widgetCanvas.y
                width: widgetCanvas.width
                height: widgetCanvas.height
            }

            WidgetContextMenu {
                id: widgetMenu
                z: 200
                screenName: bgRoot.modelData.name
            }
            Connections {
                target: GlobalStates
                function onBackgroundWidgetMenuRequested(name, window, x, y) {
                    if (window !== bgRoot) return;
                    contextMenu.close();
                    const p = widgetMenu.parent.mapFromItem(null, x, y);
                    widgetMenu.openFor(name, p.x, p.y);
                }
            }

            DesktopContextMenu {
                id: contextMenu
                onCreateGroupRequested: {
                    const c = shortcutsGrid.cellAt(contextMenu.x, contextMenu.y);
                    const gid = DesktopShortcuts.createGroup("Новая папка", c.col, c.row);
                    shortcutsGrid.startRename(gid);
                }
                onCreateShortcutRequested: {
                    DesktopShortcuts.openEditor("");
                }
            }
        }
    }
}
