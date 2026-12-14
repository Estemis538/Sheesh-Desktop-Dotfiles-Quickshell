import QtQuick
import QtQuick.Effects
import qs.modules.common

Item {
    required property var target
    property real radius: 0
    property real blur: 0
    property var offset: Qt.vector2d(0, 0)
    property real spread: 0
    property color color: "transparent"
    property bool cached: false
    anchors.fill: target
}
