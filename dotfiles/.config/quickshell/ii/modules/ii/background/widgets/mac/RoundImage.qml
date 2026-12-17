import QtQuick
import Qt5Compat.GraphicalEffects as GE

// Image clipped to a rounded rectangle (radius >= width/2 gives a circle)
Item {
    id: root
    property string source: ""
    property real radius: 12
    property int fillMode: Image.PreserveAspectCrop
    readonly property bool ready: img.status === Image.Ready
    readonly property alias status: img.status
    Image {
        id: img
        anchors.fill: parent
        visible: false
        source: root.source === "" ? "" : (root.source.startsWith("/") ? "file://" + root.source : root.source)
        fillMode: root.fillMode
        asynchronous: true
        smooth: true
        mipmap: true
        sourceSize.width: Math.max(64, root.width * 2)
        sourceSize.height: Math.max(64, root.height * 2)
    }
    Rectangle { id: mask; anchors.fill: parent; radius: root.radius; visible: false }
    GE.OpacityMask {
        anchors.fill: parent
        visible: img.status === Image.Ready
        source: img
        maskSource: mask
    }
}
