import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import qs.modules.ii.sidebarLeft
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

/**
 * Music tab of the left sidebar (Win+B).
 * Draws its own dark backdrop (blurred album art + scrim) so text and controls
 * stay readable no matter how transparent the sidebar / bright the wallpaper is.
 * Colors are fixed light-on-dark with one accent picked from the cover.
 */
Item {
    id: root

    readonly property MprisPlayer activePlayer: MprisController?.activePlayer ?? null
    readonly property var players: MprisController?.players ?? []
    readonly property bool hasPlayer: activePlayer != null
    readonly property bool isPlaying: activePlayer?.isPlaying ?? false
    // On screen = sidebar open AND this is the selected tab (SwipeView keeps other pages "visible")
    readonly property bool shownNow: GlobalStates.sidebarLeftOpen && (SwipeView.view ? SwipeView.isCurrentItem : root.visible)

    // ── Cover art: shared cache, with lookup by title when the player sends none ──
    readonly property string artSource: CoverArt.forPlayer(activePlayer)

    ColorQuantizer {
        id: quantizer
        source: root.artSource
        depth: 2
        rescaleSize: 16
    }

    // ── Fixed readable palette ──
    readonly property color colText: "#ffffff"
    readonly property color colSubtext: Qt.rgba(1, 1, 1, 0.72)
    readonly property color colFaint: Qt.rgba(1, 1, 1, 0.45)
    readonly property color colTrack: Qt.rgba(1, 1, 1, 0.18)
    readonly property color colChip: Qt.rgba(1, 1, 1, 0.10)
    readonly property color colChipHover: Qt.rgba(1, 1, 1, 0.18)
    // Accent from the cover, forced bright & saturated enough to read on the dark backdrop
    property color accent: {
        const c = quantizer.colors.length > 0 ? quantizer.colors[0] : Appearance.colors.colPrimary;
        const s = Math.max(c.hslSaturation, 0.45);
        return Qt.hsla(c.hslHue < 0 ? 0.6 : c.hslHue, s, 0.72, 1);
    }
    readonly property color accentInk: "#101014"
    Behavior on accent { ColorAnimation { duration: 400 } }

    // ── Position updates while playing and visible ──
    // Lyrics view refreshes 4×/s so the highlighted line follows the song closely
    property real livePos: 0
    Timer {
        running: root.shownNow && root.isPlaying
        interval: (root.showLyrics && Lyrics.hasSynced) ? 250 : 1000
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            root.activePlayer?.positionChanged();
            root.livePos = root.activePlayer?.position ?? 0;
        }
    }

    // ── Lyrics ──
    // Opening the tab: cover for 4 s, then lyrics (if found). Pressing "Обложка" keeps
    // the cover until the tab is opened again.
    property bool showLyrics: false
    property bool userChoseCover: false
    property bool autoArmed: false // the 4 s have passed
    function autoShowLyrics() {
        if (root.autoArmed && !root.userChoseCover && root.shownNow && Lyrics.status === "found")
            root.showLyrics = true;
    }
    onShownNowChanged: {
        if (shownNow) {
            root.showLyrics = false;
            root.userChoseCover = false;
            root.autoArmed = false;
            autoLyricsTimer.restart();
        } else {
            autoLyricsTimer.stop();
        }
    }
    Timer {
        id: autoLyricsTimer
        interval: 4000
        onTriggered: {
            root.autoArmed = true;
            root.autoShowLyrics();
        }
    }
    Connections {
        target: Lyrics
        function onStatusChanged() {
            // lyrics arrived late → switch now; new track without lyrics → back to cover
            if (Lyrics.status === "found") root.autoShowLyrics();
            else if (Lyrics.status === "none" && !root.userChoseCover) root.showLyrics = false;
        }
    }
    readonly property int lyricIndex: Lyrics.hasSynced ? Lyrics.indexAt(root.livePos) : -1
    readonly property string trackId: `${activePlayer?.trackTitle ?? ""}|${activePlayer?.trackArtist ?? ""}`
    function refreshLyrics() { if (root.shownNow && root.hasPlayer) Lyrics.ensure(root.activePlayer) }
    onTrackIdChanged: Qt.callLater(refreshLyrics)
    Connections {
        target: root
        function onShownNowChanged() { root.refreshLyrics() }
    }

    // ── Visualizer feed: only while the tab is actually on screen ──
    property list<real> visualizerPoints: []
    Process {
        id: cavaProc
        running: root.shownNow && root.isPlaying
        onRunningChanged: if (!running) root.visualizerPoints = []
        command: ["cava", "-p", `${FileUtils.trimFileProtocol(Directories.scriptPath)}/cava/raw_output_config.txt`]
        stdout: SplitParser {
            onRead: data => {
                root.visualizerPoints = data.split(";").map(p => parseFloat(p.trim())).filter(p => !isNaN(p));
            }
        }
    }

    // ═══════════ Backdrop ═══════════
    Rectangle {
        anchors.fill: parent
        color: "#15161b"
    }
    Image {
        id: backdropArt
        anchors.fill: parent
        source: root.artSource
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(96, 96) // tiny: it gets blurred anyway
        asynchronous: true
        cache: false
        visible: false
    }
    FastBlur {
        anchors.fill: parent
        source: backdropArt
        radius: 64
        opacity: backdropArt.status === Image.Ready ? 0.85 : 0
        Behavior on opacity { NumberAnimation { duration: 400 } }
    }
    // Scrim: guarantees contrast for the white text
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(0.06, 0.06, 0.08, 0.45) }
            GradientStop { position: 0.55; color: Qt.rgba(0.06, 0.06, 0.08, 0.70) }
            GradientStop { position: 1.0; color: Qt.rgba(0.06, 0.06, 0.08, 0.88) }
        }
    }

    // ═══════════ Content ═══════════
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 0
        visible: root.hasPlayer

        StyledFlickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentHeight: content.implicitHeight
            clip: true

            ColumnLayout {
                id: content
                width: parent.width
                spacing: 0

                // Source app
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    MaterialSymbol {
                        text: "music_note"
                        iconSize: 16
                        color: root.accent
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: root.activePlayer?.identity ?? ""
                        font.pixelSize: Appearance.font.pixelSize.small
                        font.weight: Font.DemiBold
                        color: root.colSubtext
                        elide: Text.ElideRight
                    }
                    // Cover ⇄ lyrics
                    Rectangle {
                        implicitHeight: 28
                        implicitWidth: lyricsChipRow.implicitWidth + 20
                        radius: 14
                        color: root.showLyrics ? ColorUtils.transparentize(root.accent, 0.75) : (lyricsChipMouse.containsMouse ? root.colChipHover : root.colChip)
                        opacity: Lyrics.status === "none" ? 0.5 : 1
                        Behavior on color { ColorAnimation { duration: 150 } }
                        RowLayout {
                            id: lyricsChipRow
                            anchors.centerIn: parent
                            spacing: 4
                            MaterialSymbol {
                                text: root.showLyrics ? "album" : "lyrics"
                                iconSize: 16
                                fill: root.showLyrics ? 1 : 0
                                color: root.showLyrics ? root.accent : root.colText
                            }
                            StyledText {
                                text: root.showLyrics ? "Обложка" : "Текст"
                                font.pixelSize: Appearance.font.pixelSize.smaller
                                font.weight: Font.DemiBold
                                color: root.showLyrics ? root.accent : root.colText
                            }
                        }
                        MouseArea {
                            id: lyricsChipMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (root.showLyrics) {
                                    root.showLyrics = false;
                                    root.userChoseCover = true; // stay on the cover
                                } else {
                                    root.showLyrics = true;
                                }
                            }
                        }
                    }
                }

                // Cover
                Item {
                    Layout.fillWidth: true
                    Layout.topMargin: 14
                    Layout.preferredHeight: width
                    Layout.maximumHeight: 360

                    StyledRectangularShadow {
                        target: cover
                        radius: cover.radius
                        blur: 30
                        offset: Qt.vector2d(0, 10)
                        color: Qt.rgba(0, 0, 0, 0.55)
                        opacity: cover.opacity
                    }
                    Rectangle {
                        id: cover
                        anchors.centerIn: parent
                        opacity: root.showLyrics ? 0 : 1
                        scale: root.showLyrics ? 0.94 : 1
                        visible: opacity > 0
                        Behavior on opacity { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                        Behavior on scale { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                        width: Math.min(parent.width, parent.height)
                        height: width
                        radius: 18
                        color: root.colChip
                        clip: true
                        layer.enabled: true
                        layer.effect: OpacityMask {
                            maskSource: Rectangle { width: cover.width; height: cover.height; radius: cover.radius }
                        }
                        MaterialSymbol {
                            anchors.centerIn: parent
                            visible: coverImg.status !== Image.Ready
                            text: "album"
                            iconSize: parent.width * 0.4
                            color: root.colFaint
                        }
                        Image {
                            id: coverImg
                            anchors.fill: parent
                            source: root.artSource
                            fillMode: Image.PreserveAspectCrop
                            sourceSize: Qt.size(width * 2, height * 2)
                            asynchronous: true
                            cache: false
                        }
                    }

                    // ── Lyrics panel (same spot as the cover) ──
                    Item {
                        id: lyricsPanel
                        anchors.fill: parent
                        opacity: root.showLyrics ? 1 : 0
                        visible: opacity > 0
                        Behavior on opacity { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }

                        // Status messages
                        StyledText {
                            anchors.centerIn: parent
                            width: parent.width - 32
                            visible: Lyrics.status !== "found"
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.WordWrap
                            text: Lyrics.status === "loading" ? "Ищу текст…" : "Текст для этой песни не найден"
                            font.pixelSize: Appearance.font.pixelSize.normal
                            color: root.colSubtext
                        }

                        // Synced lyrics: current line bright, others dim, smooth scroll
                        ListView {
                            id: lyricsList
                            anchors.fill: parent
                            visible: Lyrics.status === "found" && Lyrics.hasSynced
                            model: Lyrics.lines
                            clip: true
                            spacing: 10
                            currentIndex: root.lyricIndex
                            highlightRangeMode: ListView.ApplyRange
                            preferredHighlightBegin: height * 0.32
                            preferredHighlightEnd: height * 0.32 + 40
                            highlightMoveDuration: 550
                            highlightMoveVelocity: -1
                            boundsBehavior: Flickable.StopAtBounds
                            header: Item { height: lyricsList.height * 0.25 }
                            footer: Item { height: lyricsList.height * 0.5 }
                            // Soft fade at the top and bottom edges
                            layer.enabled: true
                            layer.effect: OpacityMask {
                                maskSource: Rectangle {
                                    width: lyricsList.width
                                    height: lyricsList.height
                                    gradient: Gradient {
                                        GradientStop { position: 0.0; color: "transparent" }
                                        GradientStop { position: 0.15; color: "white" }
                                        GradientStop { position: 0.8; color: "white" }
                                        GradientStop { position: 1.0; color: "transparent" }
                                    }
                                }
                            }

                            delegate: Item {
                                id: lyricLine
                                required property var modelData
                                required property int index
                                readonly property bool current: index === root.lyricIndex
                                readonly property bool past: index < root.lyricIndex
                                width: lyricsList.width
                                height: lineText.implicitHeight
                                StyledText {
                                    id: lineText
                                    width: parent.width - 8
                                    text: lyricLine.modelData.text.length > 0 ? lyricLine.modelData.text : "♪"
                                    wrapMode: Text.WordWrap
                                    font.pixelSize: 19
                                    font.weight: Font.Bold
                                    color: lyricLine.current ? root.colText : (lyricMouse.containsMouse ? root.colSubtext : root.colFaint)
                                    opacity: lyricLine.current ? 1 : (lyricLine.past ? 0.55 : 0.8)
                                    scale: lyricLine.current ? 1.0 : 0.94
                                    transformOrigin: Item.Left
                                    Behavior on color { ColorAnimation { duration: 350 } }
                                    Behavior on opacity { NumberAnimation { duration: 350; easing.type: Easing.OutCubic } }
                                    Behavior on scale { NumberAnimation { duration: 400; easing.type: Easing.OutBack } }
                                }
                                // Click a line → jump there
                                MouseArea {
                                    id: lyricMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: root.activePlayer?.canSeek ?? false
                                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: {
                                        root.activePlayer.position = lyricLine.modelData.t;
                                        root.livePos = lyricLine.modelData.t;
                                    }
                                }
                            }
                        }

                        // Plain lyrics (no timings available)
                        Flickable {
                            anchors.fill: parent
                            visible: Lyrics.status === "found" && !Lyrics.hasSynced
                            clip: true
                            contentHeight: plainText.implicitHeight + 24
                            boundsBehavior: Flickable.StopAtBounds
                            StyledText {
                                id: plainText
                                width: parent.width
                                wrapMode: Text.WordWrap
                                text: Lyrics.plain
                                font.pixelSize: Appearance.font.pixelSize.normal
                                lineHeight: 1.3
                                color: root.colSubtext
                            }
                        }
                    }
                }

                // Title / artist
                StyledText {
                    Layout.fillWidth: true
                    Layout.topMargin: 18
                    text: StringUtils.cleanMusicTitle(root.activePlayer?.trackTitle) || "Без названия"
                    font.pixelSize: Appearance.font.pixelSize.huge
                    font.weight: Font.Bold
                    color: root.colText
                    elide: Text.ElideRight
                    animateChange: true
                    animationDistanceX: 8
                    animationDistanceY: 0
                }
                StyledText {
                    Layout.fillWidth: true
                    Layout.topMargin: 2
                    text: root.activePlayer?.trackArtist || "Неизвестный исполнитель"
                    font.pixelSize: Appearance.font.pixelSize.normal
                    color: root.colSubtext
                    elide: Text.ElideRight
                    animateChange: true
                    animationDistanceX: 8
                    animationDistanceY: 0
                }

                // Seek
                StyledSlider {
                    Layout.fillWidth: true
                    Layout.topMargin: 14
                    visible: root.activePlayer?.canSeek ?? false
                    configuration: StyledSlider.Configuration.XS
                    highlightColor: root.accent
                    trackColor: root.colTrack
                    handleColor: root.accent
                    usePercentTooltip: false
                    tooltipContent: StringUtils.friendlyTimeForSeconds(value * (root.activePlayer?.length ?? 0))
                    value: root.activePlayer?.length ? root.activePlayer.position / root.activePlayer.length : 0
                    onMoved: if (root.activePlayer) root.activePlayer.position = value * root.activePlayer.length
                }
                Rectangle { // non-seekable players: simple progress line
                    Layout.fillWidth: true
                    Layout.topMargin: 20
                    visible: !(root.activePlayer?.canSeek ?? false)
                    implicitHeight: 4
                    radius: 2
                    color: root.colTrack
                    Rectangle {
                        height: parent.height
                        radius: 2
                        color: root.accent
                        width: parent.width * (root.activePlayer?.length ? root.activePlayer.position / root.activePlayer.length : 0)
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 4
                    StyledText {
                        text: StringUtils.friendlyTimeForSeconds(root.activePlayer?.position)
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        font.family: Appearance.font.family.numbers
                        color: root.colSubtext
                    }
                    Item { Layout.fillWidth: true }
                    StyledText {
                        text: StringUtils.friendlyTimeForSeconds(root.activePlayer?.length)
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        font.family: Appearance.font.family.numbers
                        color: root.colSubtext
                    }
                }

                // Controls
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 10
                    spacing: 10

                    MusicIconButton {
                        accent: root.accent
                        icon: "shuffle"
                        iconSize: 20
                        highlighted: MprisController?.hasShuffle ?? false
                        enabled: MprisController?.shuffleSupported ?? false
                        onClicked: MprisController.setShuffle(!MprisController.hasShuffle)
                    }
                    MusicIconButton {
                        accent: root.accent
                        icon: "skip_previous"
                        size: 48
                        iconSize: 32
                        enabled: MprisController?.canGoPrevious ?? false
                        onClicked: MprisController.previous()
                    }
                    // Play / pause
                    Rectangle {
                        implicitWidth: 64
                        implicitHeight: 64
                        radius: root.isPlaying ? 20 : 32
                        color: playMouse.containsMouse ? Qt.lighter(root.accent, 1.08) : root.accent
                        Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                        MaterialSymbol {
                            anchors.centerIn: parent
                            text: root.isPlaying ? "pause" : "play_arrow"
                            iconSize: 36
                            fill: 1
                            color: root.accentInk
                        }
                        MouseArea {
                            id: playMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: MprisController.togglePlaying()
                        }
                    }
                    MusicIconButton {
                        accent: root.accent
                        icon: "skip_next"
                        size: 48
                        iconSize: 32
                        enabled: MprisController?.canGoNext ?? false
                        onClicked: MprisController.next()
                    }
                    MusicIconButton {
                        accent: root.accent
                        readonly property var loopState: MprisController?.loopState ?? MprisLoopState.None
                        icon: loopState === MprisLoopState.Track ? "repeat_one" : "repeat"
                        iconSize: 20
                        highlighted: loopState !== MprisLoopState.None
                        enabled: MprisController?.loopSupported ?? false
                        onClicked: {
                            if (loopState === MprisLoopState.None) MprisController.setLoopState(MprisLoopState.Playlist);
                            else if (loopState === MprisLoopState.Playlist) MprisController.setLoopState(MprisLoopState.Track);
                            else MprisController.setLoopState(MprisLoopState.None);
                        }
                    }
                }

                // Player switcher (only with several players)
                StyledText {
                    Layout.topMargin: 18
                    visible: root.players.length > 1
                    text: "Плееры"
                    font.pixelSize: Appearance.font.pixelSize.small
                    font.weight: Font.DemiBold
                    color: root.colFaint
                }
                Repeater {
                    model: root.players.length > 1 ? root.players : []
                    Rectangle {
                        id: playerChip
                        required property MprisPlayer modelData
                        readonly property bool isActive: modelData === root.activePlayer
                        Layout.fillWidth: true
                        Layout.topMargin: 6
                        implicitHeight: 44
                        radius: 12
                        color: isActive ? ColorUtils.transparentize(root.accent, 0.8) : (chipMouse.containsMouse ? root.colChipHover : root.colChip)
                        border.width: isActive ? 1 : 0
                        border.color: ColorUtils.transparentize(root.accent, 0.4)
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 10
                            MaterialSymbol {
                                text: playerChip.modelData.isPlaying ? "graphic_eq" : "pause"
                                iconSize: 20
                                color: playerChip.isActive ? root.accent : root.colSubtext
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                StyledText {
                                    Layout.fillWidth: true
                                    text: playerChip.modelData.identity || "Плеер"
                                    font.pixelSize: Appearance.font.pixelSize.small
                                    font.weight: Font.DemiBold
                                    color: root.colText
                                    elide: Text.ElideRight
                                }
                                StyledText {
                                    Layout.fillWidth: true
                                    visible: text.length > 0
                                    text: playerChip.modelData.trackTitle || ""
                                    font.pixelSize: Appearance.font.pixelSize.smaller
                                    color: root.colSubtext
                                    elide: Text.ElideRight
                                }
                            }
                        }
                        MouseArea {
                            id: chipMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: MprisController.setActivePlayer(playerChip.modelData)
                        }
                    }
                }

                // ── Recently played (players don't expose what's next) ──
                StyledText {
                    Layout.topMargin: 18
                    visible: recentRepeater.count > 0
                    text: "Недавно играли"
                    font.pixelSize: Appearance.font.pixelSize.small
                    font.weight: Font.DemiBold
                    color: root.colFaint
                }
                Repeater {
                    id: recentRepeater
                    model: { root.trackId; MusicHistory.entries; return MusicHistory.recent(3); }
                    RowLayout {
                        id: recentRow
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.topMargin: 8
                        spacing: 10
                        Rectangle {
                            implicitWidth: 40
                            implicitHeight: 40
                            radius: 8
                            color: root.colChip
                            layer.enabled: true
                            layer.effect: OpacityMask {
                                maskSource: Rectangle { width: 40; height: 40; radius: 8 }
                            }
                            MaterialSymbol {
                                anchors.centerIn: parent
                                visible: recentArt.status !== Image.Ready
                                text: "music_note"
                                iconSize: 18
                                color: root.colFaint
                            }
                            Image {
                                id: recentArt
                                anchors.fill: parent
                                source: CoverArt.forTrack(recentRow.modelData.artUrl, recentRow.modelData.artist, recentRow.modelData.title)
                                sourceSize: Qt.size(80, 80)
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            StyledText {
                                Layout.fillWidth: true
                                text: StringUtils.cleanMusicTitle(recentRow.modelData.title) || recentRow.modelData.title
                                font.pixelSize: Appearance.font.pixelSize.small
                                font.weight: Font.DemiBold
                                color: root.colText
                                elide: Text.ElideRight
                            }
                            StyledText {
                                Layout.fillWidth: true
                                text: recentRow.modelData.artist || recentRow.modelData.player
                                font.pixelSize: Appearance.font.pixelSize.smaller
                                color: root.colSubtext
                                elide: Text.ElideRight
                            }
                        }
                        StyledText {
                            text: {
                                const m = Math.round((Date.now() - recentRow.modelData.time) / 60000);
                                return m < 1 ? "только что" : m < 60 ? `${m} мин` : `${Math.round(m / 60)} ч`;
                            }
                            font.pixelSize: Appearance.font.pixelSize.smaller
                            color: root.colFaint
                        }
                    }
                }
            }
        }

        // Live wave at the bottom
        MusicBottomVisualizer {
            Layout.fillWidth: true
            Layout.preferredHeight: 44
            Layout.topMargin: 6
            visible: root.isPlaying
            live: root.isPlaying && root.shownNow
            points: root.visualizerPoints
            color: root.accent
        }
    }

    // ═══════════ Nothing playing ═══════════
    ColumnLayout {
        anchors.centerIn: parent
        visible: !root.hasPlayer
        spacing: 10
        width: parent.width - 48
        MaterialSymbol {
            Layout.alignment: Qt.AlignHCenter
            text: "music_off"
            iconSize: 56
            color: root.colFaint
        }
        StyledText {
            Layout.alignment: Qt.AlignHCenter
            text: "Сейчас ничего не играет"
            font.pixelSize: Appearance.font.pixelSize.large
            font.weight: Font.DemiBold
            color: root.colText
        }
        StyledText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: "Включи музыку в Spotify, SoundCloud, браузере или любом плеере"
            font.pixelSize: Appearance.font.pixelSize.small
            color: root.colSubtext
        }
    }
}
