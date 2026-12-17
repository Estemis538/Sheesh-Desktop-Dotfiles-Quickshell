import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common.widgets

MacCard {
    id: root
    // open tasks first, keep the real index for Todo.mark*
    readonly property var rows: {
        const l = (Todo.list ?? []).map((t, i) => ({ i: i, content: t.content, done: t.done }));
        return l.filter(t => !t.done).concat(l.filter(t => t.done));
    }
    readonly property int openCount: rows.filter(r => !r.done).length
    readonly property int maxRows: isLarge ? 10 : 3
    ColumnLayout {
        anchors.fill: parent
        spacing: 6
        RowLayout {
            MaterialSymbol { text: "checklist"; iconSize: 16; color: "#ff9f0a"; fill: 1 }
            Text { text: "Задачи"; color: root.fg; font.family: root.fontMain; font.pixelSize: 14; font.weight: Font.Bold }
            Item { Layout.fillWidth: true }
            Text { text: root.openCount; color: "#ff9f0a"; font.family: root.fontNum; font.pixelSize: 20; font.weight: Font.DemiBold }
        }
        Repeater {
            model: root.rows.slice(0, root.maxRows)
            RowLayout {
                id: row
                required property var modelData
                Layout.fillWidth: true
                spacing: 9
                Rectangle {
                    width: 17; height: 17; radius: 8.5
                    color: row.modelData.done ? "#ff9f0a" : "transparent"
                    border.width: 1.6
                    border.color: row.modelData.done ? "#ff9f0a" : root.fgFaint
                    MaterialSymbol { anchors.centerIn: parent; visible: row.modelData.done; text: "check"; iconSize: 13; color: "white" }
                    MouseArea {
                        anchors.fill: parent; anchors.margins: -4
                        cursorShape: Qt.PointingHandCursor
                        onClicked: row.modelData.done ? Todo.markUnfinished(row.modelData.i) : Todo.markDone(row.modelData.i)
                    }
                }
                Text {
                    Layout.fillWidth: true
                    text: row.modelData.content
                    color: row.modelData.done ? root.fgFaint : root.fg
                    font.strikeout: row.modelData.done
                    font.family: root.fontMain
                    font.pixelSize: 13
                    elide: Text.ElideRight
                }
            }
        }
        Text {
            visible: root.rows.length === 0
            text: "Нет задач 🎉"
            color: root.fgDim; font.family: root.fontMain; font.pixelSize: 12
        }
        Item { Layout.fillHeight: true }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 26
            radius: 8
            color: root.track
            visible: root.instId !== ""
            TextInput {
                id: input
                anchors.fill: parent
                anchors.leftMargin: 10; anchors.rightMargin: 10
                verticalAlignment: TextInput.AlignVCenter
                color: root.fg
                font.family: root.fontMain
                font.pixelSize: 12
                clip: true
                onAccepted: { if (text.trim() !== "") Todo.addTask(text.trim()); text = ""; }
                Text { anchors.verticalCenter: parent.verticalCenter; visible: input.text === "" && !input.activeFocus; text: "+ Новая задача"; color: root.fgFaint; font: input.font }
            }
        }
    }
}
