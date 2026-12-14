import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// Edit mode for the depth clock: drag to move, scroll to resize. Sits above the desktop icons/widgets.
Item {
    id: root

    required property Item depthLayer
    readonly property var cfg: Config.options.background.depthEffect
    readonly property Item clock: depthLayer.clock

    visible: depthLayer.active && cfg.editMode && !GlobalStates.screenLocked

    Rectangle {
        id: frame
        x: root.clock.x + root.clock.pad * 0.6
        y: root.clock.y + root.clock.pad * 0.6
        width: root.clock.width - root.clock.pad * 1.2
        height: root.clock.height - root.clock.pad * 1.2
        radius: 24
        color: dragArea.pressed ? "#22ffffff" : "#10ffffff"
        border.width: 2
        border.color: "#ccffffff"

        MouseArea {
            id: dragArea
            anchors.fill: parent
            cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            property real grabDX: 0
            property real grabDY: 0
            onPressed: mouse => {
                const p = mapToItem(root, mouse.x, mouse.y);
                grabDX = p.x - (root.depthLayer.centerX + root.depthLayer.offsetX);
                grabDY = p.y - (root.depthLayer.centerY + root.depthLayer.offsetY);
            }
            onPositionChanged: mouse => {
                if (!pressed) return;
                const p = mapToItem(root, mouse.x, mouse.y);
                const cx = p.x - grabDX - root.depthLayer.offsetX;
                const cy = p.y - grabDY - root.depthLayer.offsetY;
                root.depthLayer.previewX = Math.max(0, Math.min(1, cx / root.width));
                root.depthLayer.previewY = Math.max(0, Math.min(1, cy / root.height));
            }
            onReleased: {
                if (root.depthLayer.previewX >= 0) {
                    root.cfg.x = Math.round(root.depthLayer.previewX * 1000) / 1000;
                    root.cfg.y = Math.round(root.depthLayer.previewY * 1000) / 1000;
                }
                root.depthLayer.previewX = -1;
                root.depthLayer.previewY = -1;
            }
            onWheel: wheel => {
                const step = wheel.angleDelta.y > 0 ? 8 : -8;
                root.cfg.size = Math.max(40, Math.min(600, root.cfg.size + step));
            }
        }
    }

    // Hint + done button
    Rectangle {
        anchors.horizontalCenter: frame.horizontalCenter
        y: frame.y + frame.height + 14 > root.height - height - 10 ? frame.y - height - 14 : frame.y + frame.height + 14
        width: hintRow.implicitWidth + 24
        height: hintRow.implicitHeight + 14
        radius: height / 2
        color: "#dd101018"

        RowLayout {
            id: hintRow
            anchors.centerIn: parent
            spacing: 10
            MaterialSymbol {
                text: "drag_pan"
                iconSize: 18
                color: "white"
            }
            StyledText {
                text: Translation.tr("Drag to move • Scroll to resize") + "  ·  " + root.cfg.size + "px"
                color: "white"
            }
            Rectangle {
                implicitWidth: doneText.implicitWidth + 20
                implicitHeight: doneText.implicitHeight + 8
                radius: height / 2
                color: doneArea.containsMouse ? "#ffffff" : "#e6e6ee"
                StyledText {
                    id: doneText
                    anchors.centerIn: parent
                    text: Translation.tr("Done")
                    color: "#101018"
                    font.weight: Font.DemiBold
                }
                MouseArea {
                    id: doneArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.cfg.editMode = false
                }
            }
        }
    }
}
