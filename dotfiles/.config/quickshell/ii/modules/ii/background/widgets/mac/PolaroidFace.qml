import QtQuick
import QtQuick.Effects
import qs.services
import qs.modules.common.widgets

MacCard {
    id: root
    showBackground: false
    padding: 0
    readonly property string path: opts?.path ?? ""
    Item {
        anchors.fill: parent
        Rectangle {
            id: paper
            anchors.centerIn: parent
            width: parent.width * 0.84
            height: parent.height * 0.92
            rotation: Number(root.opts?.tilt ?? -3)
            antialiasing: true
            color: "#fbfaf6"
            radius: 3
            RectangularShadow {
                z: -1
                anchors.fill: parent
                radius: 3
                blur: 18
                offset: Qt.vector2d(0, 6)
                color: Qt.rgba(0, 0, 0, 0.35)
            }
            RoundImage {
                id: photo
                x: 8; y: 8
                width: parent.width - 16
                height: parent.height - (root.isSmall ? 38 : 56)
                radius: 2
                source: root.path
                Rectangle {
                    anchors.fill: parent
                    visible: !photo.ready
                    color: "#e7e5df"
                    Column {
                        anchors.centerIn: parent
                        MaterialSymbol { anchors.horizontalCenter: parent.horizontalCenter; text: "add_photo_alternate"; iconSize: 28; color: "#8a867c" }
                        Text { text: "Выбрать фото"; color: "#8a867c"; font.family: root.fontMain; font.pixelSize: 10 }
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: root.instId !== ""
                        cursorShape: Qt.PointingHandCursor
                        onClicked: DesktopWidgets.instancePickRequested(root.instId, "path", "file")
                    }
                }
            }
            Text {
                anchors.top: photo.bottom
                anchors.bottom: parent.bottom
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: root.opts?.caption ?? ""
                color: "#3a3833"
                font.family: root.fontMain
                font.italic: true
                font.pixelSize: root.isSmall ? 12 : 17
                elide: Text.ElideRight
            }
        }
    }
}
