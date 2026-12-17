import QtQuick
import QtQuick.Effects
import Qt5Compat.GraphicalEffects as GE
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// Rounded photo frame. Pure visuals; an empty path shows an "add photo" placeholder.
Item {
    id: root

    property string path: ""
    property string size: "small"       // small | wide | tall | large
    property real radius: 24
    property string fit: "crop"         // crop | fit
    property real unit: 1
    property bool placeholderHint: true

    readonly property var dims: DesktopWidgets.photoSizes[size] ?? DesktopWidgets.photoSizes.small
    implicitWidth: dims.w * unit
    implicitHeight: dims.h * unit

    RectangularShadow {
        anchors.fill: parent
        radius: root.radius
        blur: 24
        offset: Qt.vector2d(0, 6)
        color: Qt.rgba(0, 0, 0, 0.3)
    }

    Rectangle {
        id: frame
        anchors.fill: parent
        radius: root.radius
        color: root.path === "" ? Qt.rgba(1, 1, 1, 0.16) : "#1a1a1e"
        border.width: root.path === "" ? 1 : 0
        border.color: Qt.rgba(1, 1, 1, 0.3)
    }

    Image {
        id: img
        anchors.fill: parent
        visible: false
        source: root.path !== "" ? (root.path.startsWith("/") ? "file://" + root.path : root.path) : ""
        fillMode: root.fit === "fit" ? Image.PreserveAspectFit : Image.PreserveAspectCrop
        asynchronous: true
        cache: true
        smooth: true
        mipmap: true
        sourceSize.width: Math.max(width, 64) * 2
        sourceSize.height: Math.max(height, 64) * 2
    }
    Rectangle {
        id: mask
        anchors.fill: parent
        radius: root.radius
        visible: false
    }
    GE.OpacityMask {
        anchors.fill: parent
        visible: root.path !== "" && img.status === Image.Ready
        source: img
        maskSource: mask
    }

    // Placeholder
    Column {
        anchors.centerIn: parent
        spacing: 6 * root.unit
        visible: root.path === "" || img.status === Image.Error
        MaterialSymbol {
            anchors.horizontalCenter: parent.horizontalCenter
            text: img.status === Image.Error ? "broken_image" : "add_photo_alternate"
            iconSize: 34 * root.unit
            color: "white"
            opacity: 0.9
        }
        Text {
            visible: root.placeholderHint
            anchors.horizontalCenter: parent.horizontalCenter
            text: img.status === Image.Error ? "Файл не найден" : "Выбрать фото"
            color: "white"
            opacity: 0.85
            font.family: Appearance.font.family.main
            font.pixelSize: 12 * root.unit
            font.weight: Font.DemiBold
        }
    }
}
