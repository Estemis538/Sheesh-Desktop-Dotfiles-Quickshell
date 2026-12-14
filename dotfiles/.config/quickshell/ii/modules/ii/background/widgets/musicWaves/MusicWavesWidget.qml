import QtQuick
import Quickshell.Services.Mpris
import Qt5Compat.GraphicalEffects
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.ii.background.widgets

// Desktop music visualizer: mirrored glowing waves that follow the sound (CAVA).
// Without playback the waves settle into a calm flat line.
AbstractBackgroundWidget {
    id: root

    configEntryName: "musicWaves"
    cursorShape: Qt.ArrowCursor

    implicitWidth: Config.options.background.widgets.musicWaves.widgetWidth
    implicitHeight: Config.options.background.widgets.musicWaves.widgetHeight

    readonly property var cfg: Config.options.background.widgets.musicWaves
    // Player the widget follows: a music (not video) player that is playing,
    // otherwise one that is paused — then the waves freeze in place. See isMusic()
    readonly property var player: {
        const all = MprisController.players;
        let paused = null;
        for (let i = 0; i < all.length; i++) {
            const p = all[i];
            if (!isMusic(p))
                continue;
            if (p.isPlaying)
                return p;
            if (!paused && p.playbackState === MprisPlaybackState.Paused)
                paused = p;
        }
        return paused;
    }
    readonly property bool playing: player?.isPlaying ?? false
    readonly property bool paused: player !== null && !playing

    readonly property var videoExts: ["mp4", "mkv", "webm", "avi", "mov", "m4v", "flv", "wmv", "ts", "m2ts", "mpg", "mpeg", "3gp", "ogv"]
    readonly property var videoPlayers: ["mpv", "vlc", "celluloid", "totem", "smplayer", "haruna", "kodi", "showtime", "clapper", "io.github.celluloid_player", "org.gnome.totem"]
    readonly property var browsers: ["firefox", "chromium", "chrome", "zen", "brave", "vivaldi", "opera", "edge", "librewolf", "floorp", "plasma-browser-integration", "yandex"]

    // Music or video? Decided from the track URL first, then from the player's name
    function isMusic(p) {
        if (!cfg.onlyMusic)
            return true;
        const meta = p.metadata ?? {};
        const url = String(meta["xesam:url"] ?? "").toLowerCase();
        const name = ((p.dbusName ?? "") + " " + (p.identity ?? "") + " " + (p.desktopEntry ?? "")).toLowerCase();
        if (url.startsWith("http")) {
            // Web: only listed music sites count (YouTube Music yes, plain YouTube no)
            const sites = (cfg.musicSites ?? "").split(",").map(x => x.trim().toLowerCase()).filter(x => x !== "");
            return sites.some(site => url.includes(site));
        }
        if (url.startsWith("file://")) {
            const ext = url.split("?")[0].split(".").pop();
            return !videoExts.includes(ext);
        }
        // No URL: browsers and video players are treated as video, music apps (Spotify, ...) as music
        if (browsers.some(b => name.includes(b)))
            return false;
        return !videoPlayers.some(v => name.includes(v));
    }
    // Shown while music is playing or paused (frozen waves); hidden when stopped or only video plays
    opacity: (root.player !== null && !(GlobalStates.screenLocked && !visibleWhenLocked)) ? 1 : 0

    // Colour templates: three gradient stops (left → middle → right)
    readonly property var presets: ({
        sunset: ["#ff7a59", "#ff4f8b", "#9b5cff"],
        ocean: ["#38d9ff", "#3b82f6", "#7c5cff"],
        neon: ["#00ffa3", "#00d1ff", "#ff2bd6"],
        aurora: ["#5cffb1", "#4ad6ff", "#b46bff"],
        fire: ["#ffd23f", "#ff8a1f", "#ff3b3b"],
        candy: ["#ffb3d9", "#c9a7ff", "#9fd8ff"],
        mono: ["#ffffff", "#e6e6f2", "#bfc4d6"],
        black: ["#050507", "#0e0e14", "#1b1b26"]
    })
    function validHex(c) { return (c ?? "").match(/^#[0-9A-Fa-f]{6}$/) !== null; }
    readonly property var stops: {
        const name = cfg.preset;
        if (name === "custom") {
            const c = [cfg.color1, cfg.color2, cfg.color3];
            if (c.every(validHex))
                return c;
        }
        return presets[name] ?? null;
    }
    readonly property color colA: stops ? stops[0] : Appearance.colors.colPrimary
    readonly property color colB: stops ? stops[1] : Appearance.colors.colTertiary
    // Dark templates: no bright glow, dark text
    readonly property bool dark: colB.hslLightness < 0.25
    readonly property color colC: stops ? stops[2] : Appearance.colors.colSecondary

    // Keep the widget still on screen when switching workspaces (cancels the wallpaper parallax)
    property real pinOffsetX: 0
    property real pinOffsetY: 0
    transform: Translate {
        x: root.cfg.pinned ? root.pinOffsetX : 0
        y: root.cfg.pinned ? root.pinOffsetY : 0
    }

    // Smoothed bar heights (0..1)
    property var levels: []
    property real phase: 0

    // CAVA runs only while this widget actually shows playing music
    // (before: it ran for any player, e.g. a YouTube video in the browser)
    Binding {
        target: CavaService
        property: "active"
        value: root.playing || (Config.options.background.widgets.music?.enable ?? false)
    }

    // Repaint cap: the waves are smooth at ~30 fps, painting at the monitor rate (144 Hz) wastes CPU
    readonly property real frameInterval: 1 / 30
    property real frameAccum: 0

    // Animation + smoothing loop; stops by itself once everything has settled
    FrameAnimation {
        id: frame
        // Paused: the loop stops, so the waves stay frozen exactly where they were
        running: root.visible && !root.paused
        onTriggered: {
            // Throttle: ~30 fps while playing, ~15 fps idle (the motion is slow anyway)
            root.frameAccum += frameTime;
            const step = root.playing ? root.frameInterval : root.frameInterval * 2;
            if (root.frameAccum < step)
                return;
            const dt = root.frameAccum;
            root.frameAccum = 0;
            const target = CavaService.visualizerPoints;
            const n = Math.max(target.length, root.levels.length, 50);
            const next = new Array(n);
            let energy = 0;
            for (let i = 0; i < n; i++) {
                const f = i / (n - 1);
                // Idle: a calm, slowly drifting "breathing" wave instead of a dead line
                const breath = 0.5 + 0.5 * Math.sin(root.phase * 0.7);
                const idle = (0.24 + 0.2 * breath)
                    * (0.55 + 0.45 * Math.sin(f * 9 + root.phase * 1.1))
                    * (0.7 + 0.3 * Math.sin(f * 17 - root.phase * 0.8));
                const t = root.playing ? Math.min(1, (target[i] ?? 0) / 1000) : Math.max(0, idle);
                const cur = root.levels[i] ?? 0;
                // fast attack, slow release → fluid motion
                // per-frame factors were tuned at ~144 fps; convert them to the real elapsed time
                const k = 1 - Math.pow(1 - (t > cur ? 0.45 : 0.12), dt * 144);
                next[i] = cur + (t - cur) * k;
                energy += next[i];
            }
            root.levels = next;
            root.phase += dt * 0.9;
            canvas.requestPaint();
        }
    }

    Canvas {
        id: canvas
        anchors.fill: parent
        anchors.bottomMargin: root.cfg.showTitle ? root.cfg.titleSize * 2 + 6 : 0
        renderTarget: Canvas.FramebufferObject
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        Connections {
            target: Appearance
            function onColorsChanged() { canvas.requestPaint(); }
        }

        function curve(ctx, pts, close) {
            // smooth path through points using midpoints + quadratic curves
            ctx.moveTo(pts[0].x, pts[0].y);
            for (let i = 1; i < pts.length - 1; i++) {
                const mx = (pts[i].x + pts[i + 1].x) / 2;
                const my = (pts[i].y + pts[i + 1].y) / 2;
                ctx.quadraticCurveTo(pts[i].x, pts[i].y, mx, my);
            }
            ctx.lineTo(pts[pts.length - 1].x, pts[pts.length - 1].y);
        }

        function drawLayer(ctx, w, h, scale, alpha, shift, lineW, glow) {
            const lv = root.levels;
            const n = Math.max(lv.length, 2);
            const mid = h / 2;
            const maxH = mid * 0.92 * scale;
            const idle = 1.5;
            const top = [], bottom = [];
            for (let i = 0; i < n; i++) {
                const f = i / (n - 1);
                // soft edges: amplitude eases out smoothly towards both ends
                const taper = Math.pow(Math.sin(Math.PI * f), 1.4);
                // a touch of travelling ripple so the layers don't move in lockstep
                const ripple = 0.06 * Math.sin(f * 14 + root.phase * 2 + shift);
                const v = Math.max(0, (lv[i] ?? 0) * (1 + ripple));
                const a = (idle + v * maxH) * taper;
                const x = f * w;
                top.push({ x: x, y: mid - a });
                bottom.push({ x: x, y: mid + a });
            }
            // edges fade out to transparent instead of ending with a hard tip
            const fade = Math.max(0.001, Math.min(0.45, (root.cfg.edgeFade ?? 20) / 100));
            const grad = ctx.createLinearGradient(0, 0, w, 0);
            grad.addColorStop(0, ColorUtils.transparentize(root.colA, 1));
            grad.addColorStop(fade * 0.5, ColorUtils.transparentize(root.colA, 1 - alpha * 0.35));
            grad.addColorStop(fade, ColorUtils.transparentize(root.colA, 1 - alpha));
            grad.addColorStop(0.5, ColorUtils.transparentize(root.colB, 1 - alpha));
            grad.addColorStop(1 - fade, ColorUtils.transparentize(root.colC, 1 - alpha));
            grad.addColorStop(1 - fade * 0.5, ColorUtils.transparentize(root.colC, 1 - alpha * 0.35));
            grad.addColorStop(1, ColorUtils.transparentize(root.colC, 1));

            // body
            ctx.beginPath();
            curve(ctx, top);
            const rev = bottom.slice().reverse();
            ctx.lineTo(rev[0].x, rev[0].y);
            curve(ctx, rev);
            ctx.closePath();
            ctx.globalAlpha = 0.35;
            ctx.fillStyle = grad;
            ctx.fill();

            // outline
            ctx.globalAlpha = 1;
            ctx.lineWidth = lineW;
            ctx.lineJoin = "round";
            ctx.lineCap = "round";
            ctx.strokeStyle = grad;
            ctx.beginPath();
            curve(ctx, top);
            ctx.stroke();
            ctx.beginPath();
            curve(ctx, bottom);
            ctx.stroke();
        }

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            ctx.clearRect(0, 0, width, height);
            // back to front: wide faint layers first, crisp one on top
            drawLayer(ctx, width, height, 1.0, 0.30, 0.0, 6, true);
            drawLayer(ctx, width, height, 0.78, 0.55, 2.1, 3, false);
            drawLayer(ctx, width, height, 0.55, 0.95, 4.2, 2, false);
            // center line
            const g = ctx.createLinearGradient(0, 0, width, 0);
            g.addColorStop(0, "transparent");
            g.addColorStop(0.5, ColorUtils.transparentize(root.colB, 0.55));
            g.addColorStop(1, "transparent");
            ctx.fillStyle = g;
            ctx.fillRect(0, height / 2 - 0.5, width, 1);
        }
    }

    // Soft bloom behind the waves
    StyledDropShadow {
        target: canvas
        color: root.dark ? Qt.rgba(0, 0, 0, 0.18) : ColorUtils.transparentize(root.colA, 0.55)
        radius: root.dark ? 10 : 18
    }

    // Track title: bold title + lighter artist, tinted with the wave gradient and softly glowing
    Item {
        id: titleBox
        visible: root.cfg.showTitle
        anchors {
            horizontalCenter: parent.horizontalCenter
            bottom: parent.bottom
        }
        width: parent.width - 20
        height: titleText.implicitHeight + artistText.implicitHeight + 2
        opacity: root.playing ? 1 : 0.6
        Behavior on opacity { NumberAnimation { duration: 300 } }

        readonly property var player: root.player ?? MprisController.activePlayer
        readonly property string trackTitle: player?.trackTitle ?? ""
        readonly property string trackArtist: player?.trackArtist ?? ""

        Column {
            id: textColumn
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width
            spacing: 2
            layer.enabled: true
            layer.effect: DropShadow {
                transparentBorder: true
                radius: 10
                samples: 21
                horizontalOffset: 0
                verticalOffset: 1
                color: root.dark ? Qt.rgba(1, 1, 1, 0.25) : ColorUtils.transparentize(root.colA, 0.45)
            }

            StyledText {
                id: titleText
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                font {
                    pixelSize: titleBox.trackTitle !== "" ? root.cfg.titleSize : Math.round(root.cfg.titleSize * 0.85)
                    family: Appearance.font.family.expressive
                    weight: titleBox.trackTitle !== "" ? Font.DemiBold : Font.Normal
                    letterSpacing: titleBox.trackTitle !== "" ? 0.6 : 2.2
                }
                color: root.dark ? "#101014" : Qt.tint("#ffffff", ColorUtils.transparentize(root.colB, 0.6))
                text: titleBox.trackTitle !== "" ? titleBox.trackTitle : "♪  " + Translation.tr("Waiting for music")
            }
            StyledText {
                id: artistText
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                visible: titleBox.trackArtist !== ""
                font {
                    pixelSize: Math.max(8, Math.round(root.cfg.titleSize * 0.72))
                    family: Appearance.font.family.expressive
                    weight: Font.Normal
                    letterSpacing: 1.4
                    capitalization: Font.AllUppercase
                }
                color: root.dark ? "#2a2a33" : ColorUtils.transparentize("#ffffff", 0.2)
                text: titleBox.trackArtist
            }
        }
    }
}
