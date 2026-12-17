import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets

// One settings row: [icon] title/subtitle ........ [controls] [›]
// Alone it is a card; inside SGroup it becomes a line of the group card.
Item {
    id: row
    property string icon: ""
    property string appIcon: ""   // desktop icon name, shown instead of `icon`
    property color iconColor: SysTheme.fgDim
    property string title: ""
    property string subtitle: ""
    property bool clickable: false
    property bool chevron: clickable
    property string chevronIcon: "chevron_right"
    property int minHeight: subtitle !== "" ? 60 : 50
    property bool topFlat: false
    property bool bottomFlat: false
    property bool selectableText: false
    default property alias trailing: trail.data
    signal clicked

    readonly property bool grouped: parent ? parent.sGroupColumn === true : false
    // first visible row of a group gets no separator line
    readonly property bool firstInGroup: {
        if (!grouped) return true;
        const kids = parent.children;
        for (let i = 0; i < kids.length; i++) {
            if (kids[i].visible && kids[i].height > 0) return kids[i] === row;
        }
        return true;
    }

    Layout.fillWidth: true
    implicitHeight: Math.max(minHeight, lay.implicitHeight + 20)

    // standalone card
    Rectangle {
        anchors.fill: parent
        visible: !row.grouped
        radius: SysTheme.radius
        topLeftRadius: row.topFlat ? 3 : radius
        topRightRadius: row.topFlat ? 3 : radius
        bottomLeftRadius: row.bottomFlat ? 3 : radius
        bottomRightRadius: row.bottomFlat ? 3 : radius
        color: row.clickable && ma.pressed ? SysTheme.cardPressed : row.clickable && ma.containsMouse ? SysTheme.cardHover : SysTheme.card
        border.width: 1
        border.color: SysTheme.border
        Behavior on color { ColorAnimation { duration: 90 } }
    }
    // grouped: separator + inset hover
    Rectangle {
        visible: row.grouped && !row.firstInGroup
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: row.icon !== "" || row.appIcon !== "" ? 54 : 16
        height: 1
        color: SysTheme.divider
    }
    Rectangle {
        visible: row.grouped && row.clickable
        anchors.fill: parent
        anchors.margins: 4
        radius: SysTheme.radius - 4
        color: ma.pressed ? SysTheme.pressed : ma.containsMouse ? SysTheme.hover : "transparent"
        Behavior on color { ColorAnimation { duration: 90 } }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        enabled: row.clickable
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: row.clicked()
    }
    RowLayout {
        id: lay
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 14
        spacing: 14
        SAppIcon {
            visible: row.appIcon !== ""
            name: row.appIcon
            implicitSize: 26
            Layout.preferredWidth: 26
        }
        MaterialSymbol {
            visible: row.icon !== "" && row.appIcon === ""
            text: row.icon
            iconSize: 20
            color: row.iconColor
            Layout.preferredWidth: 24
            horizontalAlignment: Text.AlignHCenter
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.topMargin: 8
            Layout.bottomMargin: 8
            spacing: 2
            Text {
                Layout.fillWidth: true
                text: row.title
                color: SysTheme.fg
                font.family: SysTheme.font
                font.pixelSize: 14
                elide: Text.ElideRight
            }
            TextEdit {
                Layout.fillWidth: true
                visible: row.subtitle !== ""
                text: row.subtitle
                readOnly: true
                selectByMouse: row.selectableText
                enabled: row.selectableText
                color: SysTheme.fgDim
                selectionColor: SysTheme.accent
                font.family: SysTheme.font
                font.pixelSize: 12
                wrapMode: Text.Wrap
                textFormat: TextEdit.PlainText
            }
        }
        RowLayout {
            id: trail
            spacing: 10
        }
        MaterialSymbol {
            visible: row.chevron
            text: row.chevronIcon
            iconSize: 20
            color: SysTheme.fgFaint
        }
    }
}
