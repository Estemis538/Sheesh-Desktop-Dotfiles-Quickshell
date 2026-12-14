import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets

Rectangle {
    id: taskItemRoot

    property string taskText: ""
    property bool isCompleted: false
    property int lineIndex: -1
    signal taskToggled(int index, bool completed)

    height: 36
    width: parent ? parent.width : 300
    radius: 8
    color: mouseArea.containsMouse ? Appearance.colors.colLayer1Hover : "transparent"

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        spacing: 10

        // Custom checkbox button
        Rectangle {
            id: checkBtn
            width: 20
            height: 20
            radius: 5
            color: taskItemRoot.isCompleted ? Appearance.colors.colPrimary : "transparent"
            border.color: taskItemRoot.isCompleted ? Appearance.colors.colPrimary : Appearance.colors.colOutline
            border.width: 2

            MaterialSymbol {
                anchors.centerIn: parent
                text: "check"
                iconSize: 14
                color: Appearance.colors.colOnPrimary
                visible: taskItemRoot.isCompleted
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    taskItemRoot.taskToggled(taskItemRoot.lineIndex, !taskItemRoot.isCompleted);
                }
            }
        }

        // Task text label
        StyledText {
            Layout.fillWidth: true
            text: taskItemRoot.taskText
            font.pixelSize: 13
            font.strikeout: taskItemRoot.isCompleted
            color: taskItemRoot.isCompleted ? Appearance.colors.colSubtext : Appearance.colors.colOnLayer0
            elide: Text.ElideRight
            maximumLineCount: 1
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
    }
}
