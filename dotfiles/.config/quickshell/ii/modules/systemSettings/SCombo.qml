import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.modules.common.widgets

// Drop-down. model: [{ value, label }] (or plain strings). Emits activated(value).
Rectangle {
    id: root
    property var model: []
    property var value
    property bool searchable: false
    property int popupWidth: Math.max(width, 240)
    property string placeholder: "Выберите…"
    signal activated(var value)
    readonly property var items: (model ?? []).map(m => typeof m === "object" ? m : { value: m, label: String(m) })
    readonly property string currentLabel: (items.find(i => i.value === value)?.label) ?? (value !== undefined && value !== "" ? String(value) : placeholder)

    implicitWidth: Math.min(320, Math.max(150, lbl.implicitWidth + 50))
    implicitHeight: 32
    radius: 8
    color: ma.containsMouse ? SysTheme.controlHover : SysTheme.control
    opacity: enabled ? 1 : 0.45
    Text {
        id: lbl
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.right: arrow.left
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        text: root.currentLabel
        color: SysTheme.fg
        elide: Text.ElideRight
        font.family: SysTheme.font
        font.pixelSize: 13
    }
    MaterialSymbol {
        id: arrow
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        text: "expand_more"
        iconSize: 18
        color: SysTheme.fgDim
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: { search.text = ""; pop.open(); }
    }
    Popup {
        id: pop
        y: root.height + 4
        x: root.width - width
        width: root.popupWidth
        height: Math.min(360, list.contentHeight + (root.searchable ? 48 : 0) + 12)
        padding: 6
        onOpened: {
            if (root.searchable) search.forceActiveFocus();
            const i = list.model.findIndex(m => m.value === root.value);
            if (i >= 0) list.positionViewAtIndex(i, ListView.Center);
        }
        background: Rectangle {
            radius: 10
            color: "#2a2a2f"
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.1)
        }
        contentItem: ColumnLayout {
            spacing: 6
            SField {
                id: search
                visible: root.searchable
                Layout.fillWidth: true
                placeholderText: "Поиск…"
            }
            ListView {
                id: list
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar {}
                model: {
                    const q = search.text.trim().toLowerCase();
                    return q === "" ? root.items : root.items.filter(i => i.label.toLowerCase().includes(q));
                }
                delegate: Rectangle {
                    id: opt
                    required property var modelData
                    width: ListView.view.width
                    height: 34
                    radius: 6
                    readonly property bool cur: opt.modelData.value === root.value
                    color: om.containsMouse ? SysTheme.hover : cur ? SysTheme.selected : "transparent"
                    Rectangle {
                        visible: opt.cur
                        width: 3; height: 16; radius: 1.5
                        anchors.verticalCenter: parent.verticalCenter
                        color: SysTheme.accent
                    }
                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 12
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        text: opt.modelData.label
                        color: SysTheme.fg
                        elide: Text.ElideRight
                        font.family: SysTheme.font
                        font.pixelSize: 13
                    }
                    MouseArea {
                        id: om
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { pop.close(); root.activated(opt.modelData.value); }
                    }
                }
            }
        }
    }
}
