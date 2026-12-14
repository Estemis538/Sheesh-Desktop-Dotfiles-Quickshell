import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Widgets
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.ii.background.widgets
import qs.modules.ii.sidebarLeft

AbstractBackgroundWidget {
    id: root

    configEntryName: "music"

    implicitWidth: Config.options.background.widgets.music.widgetWidth
    implicitHeight: Config.options.background.widgets.music.widgetHeight

    cursorShape: Qt.ArrowCursor

    // ── Adaptive scale factor ──────────────────────────────────────
    // Geometric mean prevents crushing when widget is very wide but short
    readonly property real scaleW: width / 320
    readonly property real scaleH: height / 180
    readonly property real scaleFactor: Math.sqrt(scaleW * scaleH)
    readonly property real sf: Math.max(0.7, Math.min(1.5, scaleFactor))

    readonly property bool hasPlayer: MprisController?.activePlayer != null
    readonly property bool waveMode: Config.options.background.widgets.music.waveMode
    readonly property bool liveMusic: Config.options.background.widgets.music.liveMusic
    readonly property var spotifyEntry: DesktopEntries.byId("spotify") ?? DesktopEntries.heuristicLookup("spotify")
    readonly property MprisPlayer activePlayer: MprisController?.activePlayer ?? null

    property var artUrl: activePlayer?.trackArtUrl ?? ""
    property string artDownloadLocation: Directories.coverArt
    property string artFileName: Qt.md5(artUrl)
    property string artFilePath: `${artDownloadLocation}/${artFileName}`
    property bool artDownloaded: false
    property string displayedArtFilePath: artDownloaded ? Qt.resolvedUrl(artFilePath) : ""

    readonly property color liveColor1: colorQuantizer?.colors[0] ?? Appearance.colors.colPrimary
    readonly property color liveColor2: colorQuantizer?.colors[1] ?? liveColor1
    readonly property color liveColor3: colorQuantizer?.colors[2] ?? liveColor2

    property var cachedVisualizerPoints: []

    Connections {
        target: CavaService
        function onVisualizerPointsChanged() {
            if (root.activePlayer?.isPlaying) {
                root.cachedVisualizerPoints = CavaService.visualizerPoints
                if (root.waveMode) waveModeVisualizer.requestPaint()
                else visualizer.requestPaint()
            }
        }
    }

    onArtFilePathChanged: {
        if (artUrl.length === 0)
            return
        coverArtDownloader.targetFile = artUrl
        coverArtDownloader.artFilePath = artFilePath
        artDownloaded = false
        coverArtDownloader.running = true
    }

    Process {
        id: coverArtDownloader
        property string targetFile: root.artUrl
        property string artFilePath: root.artFilePath
        command: ["bash", "-c", `[ -f ${artFilePath} ] || curl -4 -sSL '${targetFile}' -o '${artFilePath}'`]
        onExited: () => { root.artDownloaded = true }
    }

    ColorQuantizer {
        id: colorQuantizer
        source: root.displayedArtFilePath
        depth: 3
        rescaleSize: 4
    }

    Component.onCompleted: {
        CavaService.active = true
        if (artUrl.length > 0) {
            coverArtDownloader.targetFile = artUrl
            coverArtDownloader.artFilePath = artFilePath
            coverArtDownloader.running = true
        }
    }
    Component.onDestruction: CavaService.active = false

    Timer {
        running: activePlayer?.playbackState == MprisPlaybackState.Playing
        interval: Config.options.resources.updateInterval
        repeat: true
        onTriggered: {
            if (activePlayer)
                activePlayer.positionChanged()
        }
    }

    function openSpotify() {
        if (spotifyEntry)
            spotifyEntry.execute()
        else
            Quickshell.execDetached(["spotify"])
    }

    function paintVisualizer(ctx, w, h, fillRatio) {
        const values = root.cachedVisualizerPoints
        const maxVal = 1000
        const n = values.length
        if (n < 2 || w <= 0 || h <= 0)
            return

        const smoothing = 2
        const smoothPoints = []
        for (let i = 0; i < n; ++i) {
            let sum = 0
            let count = 0
            for (let j = -smoothing; j <= smoothing; ++j) {
                const idx = Math.max(0, Math.min(n - 1, i + j))
                sum += values[idx]
                count++
            }
            smoothPoints.push(sum / count)
        }

        ctx.beginPath()
        ctx.moveTo(0, h)
        for (let i = 0; i < n; ++i) {
            const x = i * w / (n - 1)
            const y = h - (smoothPoints[i] / maxVal) * h * fillRatio
            ctx.lineTo(x, y)
        }
        ctx.lineTo(w, h)
        ctx.lineTo(0, h)
        ctx.closePath()

        const baseColorStr = Config.options.background.widgets.music.customColor || Appearance.colors.colPrimary
        const baseColor = Qt.color(baseColorStr)
        const gradient = ctx.createLinearGradient(0, 0, 0, h)
        gradient.addColorStop(0, Qt.rgba(baseColor.r, baseColor.g, baseColor.b, waveMode ? 0.55 : 0.4))
        gradient.addColorStop(1, Qt.rgba(baseColor.r, baseColor.g, baseColor.b, waveMode ? 0.08 : 0.05))

        ctx.fillStyle = gradient
        ctx.fill()

        ctx.strokeStyle = Qt.rgba(baseColor.r, baseColor.g, baseColor.b, waveMode ? 0.75 : 0.6)
        ctx.lineWidth = waveMode ? 2 : 1.5
        ctx.stroke()
    }

    StyledDropShadow {
        target: backgroundShape
        visible: Config.options.background.widgets.music.showBackground
    }

    Rectangle {
        id: backgroundShape
        anchors.fill: parent
        radius: Config.options.background.widgets.music.borderRadius
        clip: true

        color: {
            let cfg = Config.options.background.widgets.music
            if (!cfg.showBackground) return "transparent"
            if (cfg.liveMusic && root.hasPlayer)
                return Qt.rgba(0, 0, 0, 0.15)
            let base = cfg.customColor || Appearance.colors.colLayer0
            return ColorUtils.applyAlpha(base, cfg.opacity)
        }
        border.color: {
            let cfg = Config.options.background.widgets.music
            if (!cfg.showBackground) return "transparent"
            return ColorUtils.transparentize(Appearance.colors.colOnLayer0, 0.92)
        }
        border.width: Config.options.background.widgets.music.showBackground ? 1 : 0

        layer.enabled: Config.options.background.widgets.music.showBackground && Config.options.background.widgets.music.blurRadius > 0
        layer.effect: GaussianBlur {
            radius: Config.options.background.widgets.music.blurRadius
            samples: Math.min(60, Config.options.background.widgets.music.blurRadius * 2 + 1)
        }

        // ── Live Music: subtle color blobs inside widget ──────────
        Canvas {
            id: liveMusicCanvas
            anchors.fill: parent
            visible: root.liveMusic && root.hasPlayer
            opacity: 0.85

            layer.enabled: true
            layer.effect: GaussianBlur {
                radius: 40
                samples: 81
                transparentBorder: true
            }

            property real phase: 0

            Timer {
                interval: 20
                running: liveMusicCanvas.visible
                repeat: true
                onTriggered: {
                    liveMusicCanvas.phase += 0.012 * (root.activePlayer?.isPlaying ? 1.0 : 0.35)
                    if (liveMusicCanvas.phase > Math.PI * 200)
                        liveMusicCanvas.phase = 0
                    liveMusicCanvas.requestPaint()
                }
            }

            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()

            onPaint: {
                const ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)
                const p = phase
                const w = width
                const h = height

                // 3 larger blobs to merge and create a water effect
                const blobRadius = Math.min(w, h) * 0.55

                const blobs = [
                    {
                        cx: w * (0.25 + 0.2 * Math.sin(p * 0.7)),
                        cy: h * (0.35 + 0.15 * Math.cos(p * 0.6)),
                        r: blobRadius * (0.8 + 0.25 * Math.sin(p * 0.5)),
                        color: root.liveColor1,
                        alpha: 0.6
                    },
                    {
                        cx: w * (0.75 + 0.15 * Math.cos(p * 0.55)),
                        cy: h * (0.65 + 0.2 * Math.sin(p * 0.45)),
                        r: blobRadius * (0.7 + 0.3 * Math.cos(p * 0.65)),
                        color: root.liveColor2,
                        alpha: 0.55
                    },
                    {
                        cx: w * (0.5 + 0.25 * Math.sin(p * 0.4 + 1.2)),
                        cy: h * (0.75 + 0.15 * Math.cos(p * 0.8)),
                        r: blobRadius * (0.65 + 0.25 * Math.sin(p * 0.7 + 0.8)),
                        color: root.liveColor3,
                        alpha: 0.5
                    }
                ]

                ctx.globalCompositeOperation = "lighter"
                for (let i = 0; i < blobs.length; ++i) {
                    const blob = blobs[i]
                    const gradient = ctx.createRadialGradient(
                        blob.cx, blob.cy, 0,
                        blob.cx, blob.cy, blob.r
                    )
                    gradient.addColorStop(0, Qt.rgba(blob.color.r, blob.color.g, blob.color.b, blob.alpha))
                    gradient.addColorStop(0.4, Qt.rgba(blob.color.r, blob.color.g, blob.color.b, blob.alpha * 0.5))
                    gradient.addColorStop(1, Qt.rgba(blob.color.r, blob.color.g, blob.color.b, 0))
                    ctx.fillStyle = gradient
                    ctx.beginPath()
                    ctx.arc(blob.cx, blob.cy, blob.r, 0, Math.PI * 2)
                    ctx.fill()
                }
            }
        }
    }

    // Wave-only mode — visualizer fills the entire widget edge-to-edge
    Canvas {
        id: waveModeVisualizer
        anchors.fill: parent
        z: 1
        visible: waveMode
        opacity: visible ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 200 } }
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()

        onPaint: {
            const ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            root.paintVisualizer(ctx, width, height, 0.95)
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Math.max(6, Math.round(14 * sf))
        spacing: Math.max(4, Math.round(6 * sf))
        z: 2
        visible: !waveMode
        opacity: visible ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 200 } }

        // ── Top Row: Album Art + Track Info + Controls ─────────────
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.max(40, Math.round(64 * sf))
            Layout.rightMargin: Math.max(8, Math.round(20 * sf))
            spacing: Math.max(8, Math.round(12 * sf))
            visible: hasPlayer

            Rectangle {
                id: albumArtBg
                width: Math.max(40, Math.min(72, Math.round(64 * sf)))
                height: width
                radius: Math.max(6, Config.options.background.widgets.music.albumArtRadius * sf)
                color: ColorUtils.transparentize(Appearance.colors.colLayer1, 0.3)

                layer.enabled: true
                layer.effect: OpacityMask {
                    maskSource: Rectangle {
                        width: albumArtBg.width
                        height: albumArtBg.height
                        radius: albumArtBg.radius
                    }
                }

                Image {
                    anchors.fill: parent
                    source: activePlayer?.trackArtUrl ?? ""
                    fillMode: Image.PreserveAspectCrop
                    visible: status === Image.Ready
                }

                MaterialSymbol {
                    anchors.centerIn: parent
                    text: "music_note"
                    iconSize: Math.max(20, Math.round(28 * sf))
                    color: ColorUtils.transparentize(Appearance.colors.colOnLayer1, 0.3)
                    visible: (activePlayer?.trackArtUrl ?? "") === "" ||
                             !(parent.children[0].status === Image.Ready)
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Math.round(2 * sf)

                Text {
                    Layout.fillWidth: true
                    text: StringUtils.cleanMusicTitle(activePlayer?.trackTitle)
                        || MprisController?.activeTrack?.title
                        || "Нет музыки"
                    font.pixelSize: Math.max(12, Math.round(14 * sf))
                    font.weight: Font.DemiBold
                    color: "white"
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    text: activePlayer?.trackArtist
                        || MprisController?.activeTrack?.artist
                        || "Неизвестен"
                    font.pixelSize: Math.max(10, Math.round(11 * sf))
                    color: Qt.rgba(1, 1, 1, 0.65)
                    elide: Text.ElideRight
                }
            }

            // ── Playback Controls (Right Aligned) ─────────────
            RowLayout {
                Layout.alignment: Qt.AlignVCenter
                spacing: Math.max(8, Math.round(10 * sf))

                MaterialSymbol {
                    id: prevBtn
                    text: "skip_previous"
                    iconSize: Math.max(18, Math.round(22 * sf))
                    color: MprisController?.canGoPrevious ? "white" : ColorUtils.transparentize(Appearance.colors.colOnLayer0, 0.7)
                }

                Rectangle {
                    id: playPauseBtn
                    width: Math.max(28, Math.round(36 * sf))
                    height: width
                    radius: width / 2
                    color: {
                        let cfg = Config.options.background.widgets.music
                        let base = cfg.buttonColor || Appearance.colors.colPrimary
                        return ColorUtils.transparentize(base, 0.2)
                    }

                    MaterialSymbol {
                        anchors.centerIn: parent
                        text: MprisController?.isPlaying ? "pause" : "play_arrow"
                        iconSize: parent.width * 0.5
                        color: "white"
                    }
                }

                MaterialSymbol {
                    id: nextBtn
                    text: "skip_next"
                    iconSize: Math.max(18, Math.round(22 * sf))
                    color: MprisController?.canGoNext ? "white" : ColorUtils.transparentize(Appearance.colors.colOnLayer0, 0.7)
                }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: hasPlayer
        }

        // ── Progress / Seek Bar ────────────────────────────────────
        Item {
            id: progressItem
            Layout.fillWidth: true
            Layout.preferredHeight: Math.max(16, Math.round(20 * sf))
            visible: hasPlayer

            property real position: activePlayer?.position ?? 0
            property real duration: activePlayer?.length ?? 0
            property real progress: duration > 0 ? Math.min(1, position / duration) : 0

            Connections {
                target: activePlayer
                function onPositionChanged() {
                    progressItem.position = activePlayer.position
                }
                function onLengthChanged() {
                    progressItem.duration = activePlayer.length
                }
            }

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: progressBg.verticalCenter
                text: StringUtils.friendlyTimeForSeconds(progressItem.position)
                font.pixelSize: Math.max(9, Math.round(10 * sf))
                font.weight: Font.Medium
                color: Qt.rgba(1, 1, 1, 0.75)
            }

            Text {
                anchors.right: parent.right
                anchors.verticalCenter: progressBg.verticalCenter
                text: StringUtils.friendlyTimeForSeconds(progressItem.duration)
                font.pixelSize: Math.max(9, Math.round(10 * sf))
                font.weight: Font.Medium
                color: Qt.rgba(1, 1, 1, 0.75)
            }

            Rectangle {
                id: progressBg
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: Math.max(28, Math.round(34 * sf))
                anchors.rightMargin: Math.max(28, Math.round(34 * sf))
                anchors.verticalCenter: parent.verticalCenter
                height: Math.max(2, Math.round(4 * sf))
                radius: height / 2
                color: Qt.rgba(1, 1, 1, 0.18)

                Rectangle {
                    width: parent.width * progressItem.progress
                    height: parent.height
                    radius: parent.radius
                    color: Appearance.colors.colPrimary
                }
            }
        }

        // ── Idle state ─────────────────────────────────────────────
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: !hasPlayer
            spacing: Math.round(10 * sf)

            Item { Layout.fillHeight: true }

            MaterialSymbol {
                Layout.alignment: Qt.AlignHCenter
                text: "music_note"
                iconSize: Math.round(46 * sf)
                color: ColorUtils.transparentize(Appearance.colors.colOnLayer0, 0.28)
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                Layout.fillWidth: true
                text: "Музыка не играет"
                font.pixelSize: Math.round(13 * sf)
                font.weight: Font.Medium
                color: ColorUtils.transparentize(Appearance.colors.colOnLayer0, 0.42)
                horizontalAlignment: Text.AlignHCenter
            }

            Item { Layout.preferredHeight: Math.round(52 * sf) }

            Item { Layout.fillHeight: true }
        }
    }

    // ── Bottom visualizer ──────────────────────────────────────────
    Canvas {
        id: visualizer
        z: 1
        visible: hasPlayer && !waveMode
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: Math.max(Math.round(36 * sf), root.height * 0.28)
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()

        onPaint: {
            const ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            root.paintVisualizer(ctx, width, height, 0.85)
        }
    }

    // ── Spotify shortcut ───────────────────────────────────────────
    Item {
        id: spotifyBtn
        width: Math.round(48 * sf)
        height: Math.round(48 * sf)
        z: 11
        visible: !waveMode && !hasPlayer
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.leftMargin: Math.max(12, Math.round(14 * sf))
        anchors.bottomMargin: Math.max(12, Math.round(14 * sf))

        IconImage {
            anchors.centerIn: parent
            width: spotifyHover.containsMouse ? Math.round(38 * sf) : Math.round(34 * sf)
            height: width
            source: Quickshell.iconPath(root.spotifyEntry?.icon ?? "spotify", "audio-x-generic")
            opacity: spotifyHover.containsMouse ? 1 : 0.85
            Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: 140 } }
        }

        MouseArea {
            id: spotifyHover
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.openSpotify()
        }
    }

    // ── Mode toggle ────────────────────────────────────────────────
    Item {
        id: modeToggleBtn
        width: Math.round(28 * sf)
        height: Math.round(28 * sf)
        z: 11
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: Math.round(8 * sf)
        anchors.rightMargin: Math.round(10 * sf)
        scale: modeToggleHover.pressed ? 0.9 : (modeToggleHover.containsMouse ? 1.08 : 1)
        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

        MaterialSymbol {
            anchors.centerIn: parent
            text: waveMode ? "graphic_eq" : "music_note"
            iconSize: Math.round(18 * sf)
            color: waveMode
                ? "#a78bfa"
                : (modeToggleHover.containsMouse
                    ? ColorUtils.transparentize(Appearance.colors.colOnLayer0, 0.85)
                    : ColorUtils.transparentize(Appearance.colors.colOnLayer0, 0.55))
            Behavior on color { ColorAnimation { duration: 120 } }
        }

        MouseArea {
            id: modeToggleHover
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Config.options.background.widgets.music.waveMode = !Config.options.background.widgets.music.waveMode
        }
    }

    // ── Drag overlay ───────────────────────────────────────────────
    MouseArea {
        id: dragOverlay
        anchors.fill: parent
        z: 10
        cursorShape: root.draggable
            ? (pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor)
            : Qt.ArrowCursor
        propagateComposedEvents: true

        property real dragStartX: 0
        property real dragStartY: 0
        property bool isDragging: false

        onPressed: (mouse) => {
            dragStartX = mouse.x
            dragStartY = mouse.y
            isDragging = false
            root.animateXPos = false
            root.animateYPos = false
        }

        onReleased: (mouse) => {
            root.animateXPos = true
            root.animateYPos = true
        }

        onPositionChanged: (mouse) => {
            if (!root.draggable) return
            let dx = mouse.x - dragStartX
            let dy = mouse.y - dragStartY
            if (!isDragging && (Math.abs(dx) > 3 || Math.abs(dy) > 3))
                isDragging = true
            if (isDragging) {
                let newX = root.x + dx
                let newY = root.y + dy
                newX = Math.max(0, Math.min(newX, root.scaledScreenWidth - root.width))
                newY = Math.max(0, Math.min(newY, root.scaledScreenHeight - root.height))
                root.configEntry.x = newX
                root.configEntry.y = newY
            }
        }

        onClicked: (mouse) => {
            if (isDragging) return
            if (waveMode) return

            let localPlayPause = playPauseBtn.mapFromItem(dragOverlay, mouse.x, mouse.y)
            if (localPlayPause.x >= 0 && localPlayPause.x <= playPauseBtn.width &&
                localPlayPause.y >= 0 && localPlayPause.y <= playPauseBtn.height &&
                playPauseBtn.visible) {
                MprisController.togglePlaying()
                return
            }
            let localPrev = prevBtn.mapFromItem(dragOverlay, mouse.x, mouse.y)
            if (localPrev.x >= 0 && localPrev.x <= prevBtn.width &&
                localPrev.y >= 0 && localPrev.y <= prevBtn.height &&
                prevBtn.visible && MprisController?.canGoPrevious) {
                MprisController.previous()
                return
            }
            let localNext = nextBtn.mapFromItem(dragOverlay, mouse.x, mouse.y)
            if (localNext.x >= 0 && localNext.x <= nextBtn.width &&
                localNext.y >= 0 && localNext.y <= nextBtn.height &&
                nextBtn.visible && MprisController?.canGoNext) {
                MprisController.next()
                return
            }
            let localProg = progressBg.mapFromItem(dragOverlay, mouse.x, mouse.y)
            if (localProg.x >= -4 && localProg.x <= progressBg.width + 4 &&
                localProg.y >= -4 && localProg.y <= progressBg.height + 4 &&
                progressBg.visible) {
                let frac = Math.max(0, Math.min(1, localProg.x / progressBg.width))
                let dur = activePlayer?.length ?? 0
                if (dur > 0 && activePlayer?.positionSupported)
                    activePlayer.position = frac * dur
            }
        }
    }

    // Time Formatting Utility
    function formatTime(us) {
        if (!us || us <= 0) return "0:00"
        let s = Math.floor(us / 1000000)
        let m = Math.floor(s / 60)
        s = s % 60
        return m + ":" + String(s).padStart(2, "0")
    }
}
