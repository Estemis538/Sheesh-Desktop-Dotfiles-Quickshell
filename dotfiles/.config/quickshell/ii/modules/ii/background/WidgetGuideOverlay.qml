import QtQuick
import qs.services
import qs.modules.common

// Shown only while a widget is being dragged:
//  • a thin outline of the widget's REAL size where it will actually land
//    (moved to the nearest free spot if the place is taken, red when there is no room);
//  • yellow guide lines when its edge or centre lines up exactly with another widget.
// Purely visual: it never takes input.
Item {
    id: root
    enabled: false
    readonly property var g: DesktopWidgets.dragGuide
    visible: g !== null && !DesktopWidgets.dragOverGallery
    readonly property color lineColor: "#ffd60a"

    // Where the widget would really be put (debounced: the free-spot search is not free)
    property var landing: null
    property bool noRoom: false
    onGChanged: if (g) landingTimer.restart(); else { landing = null; noRoom = false; }
    Timer {
        id: landingTimer
        interval: 50
        onTriggered: {
            const g = root.g;
            if (!g) return;
            const spot = DesktopShortcuts.findWidgetSpot(g.name, g.w, g.h, g.x, g.y);
            root.noRoom = spot === null;
            root.landing = spot ? { x: spot.x, y: spot.y, w: g.w, h: g.h } : { x: g.x, y: g.y, w: g.w, h: g.h };
        }
    }
    readonly property bool moved: landing !== null && g !== null && (Math.abs(landing.x - g.x) > 1 || Math.abs(landing.y - g.y) > 1)

    // Real size, at the current spot (the dragged widget itself is slightly enlarged)
    Rectangle {
        visible: root.g !== null && !root.moved
        x: root.g?.x ?? 0
        y: root.g?.y ?? 0
        width: root.g?.w ?? 0
        height: root.g?.h ?? 0
        radius: 22
        color: root.noRoom ? Qt.rgba(1, 0.27, 0.23, 0.18) : "transparent"
        border.width: 2
        border.color: root.noRoom ? "#ff453a" : Qt.rgba(1, 1, 1, 0.85)
    }
    // The place is taken: this is where it will go instead
    Rectangle {
        visible: root.moved && !root.noRoom
        x: root.landing?.x ?? 0
        y: root.landing?.y ?? 0
        width: root.landing?.w ?? 0
        height: root.landing?.h ?? 0
        radius: 22
        color: Qt.rgba(1, 1, 1, 0.12)
        border.width: 2
        border.color: Qt.rgba(1, 1, 1, 0.7)
        Behavior on x { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        Behavior on y { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
    }
    Rectangle {
        visible: root.noRoom
        x: (root.g?.x ?? 0) + ((root.g?.w ?? 0) - width) / 2
        y: (root.g?.y ?? 0) + (root.g?.h ?? 0) + 8
        width: noRoomText.implicitWidth + 20
        height: 26
        radius: 13
        color: "#ff453a"
        Text {
            id: noRoomText
            anchors.centerIn: parent
            text: "Нет места"
            color: "white"
            font.family: Appearance.font.family.main
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }
    }

    // Alignment lines
    Repeater {
        model: root.g?.lines ?? []
        Item {
            id: line
            required property var modelData
            readonly property bool vertical: Math.abs(modelData.x1 - modelData.x2) < 0.5
            x: Math.min(modelData.x1, modelData.x2) - (vertical ? 1 : 0)
            y: Math.min(modelData.y1, modelData.y2) - (vertical ? 0 : 1)
            width: vertical ? 2 : Math.abs(modelData.x2 - modelData.x1)
            height: vertical ? Math.abs(modelData.y2 - modelData.y1) : 2
            Rectangle {
                anchors.fill: parent
                color: root.lineColor
                opacity: 0.95
            }
            // end marks
            Rectangle {
                width: 6; height: 6; radius: 3
                color: root.lineColor
                x: line.vertical ? -2 : -3
                y: line.vertical ? -3 : -2
            }
            Rectangle {
                width: 6; height: 6; radius: 3
                color: root.lineColor
                x: line.vertical ? -2 : line.width - 3
                y: line.vertical ? line.height - 3 : -2
            }
        }
    }
}
