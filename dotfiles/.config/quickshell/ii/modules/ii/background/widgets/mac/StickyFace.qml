import QtQuick
import qs.services

MacCard {
    id: root
    readonly property var palette: ({
        "yellow": ["#fde68a", "#5c4813"], "pink": ["#fbcfe8", "#6b1d45"], "green": ["#bbf7d0", "#14532d"],
        "blue": ["#bfdbfe", "#1e3a8a"], "purple": ["#ddd6fe", "#4c1d95"],
    })
    readonly property var pal: palette[opts?.color ?? "yellow"] ?? palette.yellow
    customBg: pal[0]
    radius: 18
    padding: 14
    readonly property string savedText: opts?.text ?? ""
    onSavedTextChanged: if (!edit.activeFocus && edit.text !== savedText) edit.text = savedText
    Component.onCompleted: edit.text = savedText
    Rectangle {
        parent: root
        z: 0.5
        anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right
        height: 22
        topLeftRadius: root.radius; topRightRadius: root.radius
        color: Qt.darker(root.pal[0], 1.06)
    }
    Flickable {
        anchors.fill: parent
        anchors.topMargin: 6
        contentHeight: edit.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        TextEdit {
            id: edit
            width: parent.width
            wrapMode: TextEdit.Wrap
            color: root.pal[1]
            selectionColor: Qt.darker(root.pal[0], 1.3)
            font.family: root.fontMain
            font.pixelSize: root.isSmall ? 14 : 16
            font.weight: Font.Medium
            readOnly: root.instId === ""
            onTextChanged: if (activeFocus) saveTimer.restart()
            onActiveFocusChanged: if (!activeFocus) root.save()
            Text {
                visible: edit.text === "" && !edit.activeFocus
                text: "Напишите что-нибудь…"
                width: edit.width
                wrapMode: Text.Wrap
                color: root.pal[1]
                opacity: 0.5
                font: edit.font
            }
        }
    }
    Timer { id: saveTimer; interval: 900; onTriggered: root.save() }
    function save() {
        if (root.instId !== "" && edit.text !== root.savedText) DesktopWidgets.updateInstanceOpts(root.instId, { text: edit.text });
    }
}
