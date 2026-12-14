import qs
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import QtQuick
import QtQuick.Effects

/**
 * Animated, cover-tinted fluid background for the music tab hero area.
 * When showCoverArt is false, only extracted accent colors animate (no album image).
 */
Item {
    id: root

    property string artSource: ""
    property color accentColor1: Appearance.m3colors.m3primary
    property color accentColor2: Appearance.m3colors.m3secondary
    property color accentColor3: Appearance.m3colors.m3tertiary
    property bool showCoverArt: true
    property bool animate: true
    property real animationSpeed: 1.0
    property real phase: 0

    Timer {
        interval: 16
        running: root.animate && root.visible && GlobalStates.sidebarLeftOpen
        repeat: true
        onTriggered: {
            root.phase += 0.018 * root.animationSpeed;
            if (root.phase > Math.PI * 200)
                root.phase = 0;
            fluidCanvas.requestPaint();
        }
    }

    Rectangle {
        anchors.fill: parent
        color: root.showCoverArt ? "transparent" : "#060608"
    }

    StyledImage {
        id: blurredArt
        anchors.fill: parent
        source: root.artSource
        fillMode: Image.PreserveAspectCrop
        cache: false
        antialiasing: true
        asynchronous: true
        visible: root.showCoverArt && root.artSource.length > 0

        layer.enabled: true
        layer.effect: MultiEffect {
            source: blurredArt
            saturation: 1.35
            blurEnabled: true
            blurMax: 56
            blur: 0.95
        }
    }

    Canvas {
        id: fluidCanvas
        anchors.fill: parent
        opacity: root.showCoverArt ? 0.9 : 1.0

        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()

        Connections {
            target: root
            function onAccentColor1Changed() { fluidCanvas.requestPaint() }
            function onAccentColor2Changed() { fluidCanvas.requestPaint() }
            function onAccentColor3Changed() { fluidCanvas.requestPaint() }
            function onShowCoverArtChanged() { fluidCanvas.requestPaint() }
        }

        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);

            const p = root.phase;
            const blobs = root.showCoverArt ? [
                {
                    cx: 0.32 + 0.14 * Math.sin(p),
                    cy: 0.42 + 0.11 * Math.cos(p * 0.85),
                    r: 0.58,
                    color: root.accentColor1,
                    alpha: 0.58
                },
                {
                    cx: 0.68 + 0.12 * Math.cos(p * 1.15),
                    cy: 0.58 + 0.13 * Math.sin(p * 0.92),
                    r: 0.52,
                    color: root.accentColor2,
                    alpha: 0.58
                },
                {
                    cx: 0.5 + 0.16 * Math.sin(p * 0.72 + 1.4),
                    cy: 0.34 + 0.1 * Math.cos(p * 1.25),
                    r: 0.48,
                    color: root.accentColor3,
                    alpha: 0.58
                }
            ] : [
                {
                    cx: 0.22 + 0.18 * Math.sin(p * 0.9),
                    cy: 0.48 + 0.14 * Math.cos(p * 0.75),
                    r: 0.92,
                    color: root.accentColor1,
                    alpha: 0.72
                },
                {
                    cx: 0.78 + 0.16 * Math.cos(p * 1.05),
                    cy: 0.52 + 0.12 * Math.sin(p * 0.88),
                    r: 0.88,
                    color: root.accentColor2,
                    alpha: 0.68
                },
                {
                    cx: 0.5 + 0.22 * Math.sin(p * 0.65 + 1.1),
                    cy: 0.38 + 0.16 * Math.cos(p * 1.18),
                    r: 0.78,
                    color: root.accentColor3,
                    alpha: 0.62
                },
                {
                    cx: 0.08 + 0.1 * Math.cos(p * 1.3),
                    cy: 0.62 + 0.1 * Math.sin(p * 0.95),
                    r: 0.72,
                    color: root.accentColor2,
                    alpha: 0.55
                },
                {
                    cx: 0.92 + 0.08 * Math.sin(p * 0.8),
                    cy: 0.68 + 0.12 * Math.cos(p * 1.1),
                    r: 0.68,
                    color: root.accentColor1,
                    alpha: 0.5
                }
            ];

            ctx.globalCompositeOperation = "lighter";
            const sizeBase = Math.max(width, height);
            for (let i = 0; i < blobs.length; ++i) {
                const blob = blobs[i];
                const x = blob.cx * width;
                const y = blob.cy * height;
                const radius = blob.r * sizeBase;
                const gradient = ctx.createRadialGradient(x, y, 0, x, y, radius);
                gradient.addColorStop(0, Qt.rgba(blob.color.r, blob.color.g, blob.color.b, blob.alpha));
                gradient.addColorStop(0.35, Qt.rgba(blob.color.r, blob.color.g, blob.color.b, blob.alpha * 0.55));
                gradient.addColorStop(0.7, Qt.rgba(blob.color.r, blob.color.g, blob.color.b, blob.alpha * 0.18));
                gradient.addColorStop(1, Qt.rgba(blob.color.r, blob.color.g, blob.color.b, 0));
                ctx.fillStyle = gradient;
                ctx.beginPath();
                ctx.arc(x, y, radius, 0, Math.PI * 2);
                ctx.fill();
            }
        }

        layer.enabled: true
        layer.effect: MultiEffect {
            source: fluidCanvas
            blurEnabled: true
            blurMax: root.showCoverArt ? 36 : 52
            blur: root.showCoverArt ? 0.88 : 0.96
            saturation: root.showCoverArt ? 1.25 : 1.45
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: root.showCoverArt
        color: ColorUtils.transparentize(root.accentColor1, 0.58)

        Behavior on color {
            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: !root.showCoverArt
        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.35) }
            GradientStop { position: 0.5; color: Qt.rgba(0, 0, 0, 0.08) }
            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.45) }
        }
    }
}
