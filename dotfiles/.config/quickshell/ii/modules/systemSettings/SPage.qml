import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.modules.common.widgets

// Scrollable settings page with a breadcrumb title: "Система › Экран"
ScrollView {
    id: page
    property string pageId: SysApp.page
    property string description: ""
    default property alias content: col.data
    clip: true
    contentWidth: availableWidth
    topPadding: 26
    bottomPadding: 40
    ScrollBar.vertical.policy: ScrollBar.AsNeeded

    ColumnLayout {
        id: col
        x: Math.max(28, (page.availableWidth - width) / 2)
        width: Math.min(page.availableWidth - 56, 860)
        spacing: 6

        RowLayout {
            Layout.leftMargin: 4
            spacing: 6
            Repeater {
                model: {
                    const out = [];
                    let id = page.pageId;
                    while (id) {
                        const info = SysApp.pages[id];
                        if (!info) break;
                        out.unshift({ id: id, title: info.title });
                        id = info.parent ?? "";
                    }
                    return out;
                }
                RowLayout {
                    id: crumb
                    required property var modelData
                    required property int index
                    readonly property bool last: crumb.modelData.id === page.pageId
                    spacing: 6
                    MaterialSymbol {
                        visible: crumb.index > 0
                        text: "chevron_right"
                        iconSize: 22
                        color: SysTheme.fgFaint
                    }
                    Text {
                        text: crumb.modelData.title
                        color: crumb.last ? SysTheme.fg : (crumbMouse.containsMouse ? SysTheme.fg : SysTheme.fgFaint)
                        font.family: SysTheme.font
                        font.pixelSize: 24
                        font.weight: Font.DemiBold
                        Behavior on color { ColorAnimation { duration: 100 } }
                        MouseArea {
                            id: crumbMouse
                            anchors.fill: parent
                            enabled: !crumb.last
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: SysApp.open(crumb.modelData.id)
                        }
                    }
                }
            }
        }
        Text {
            Layout.fillWidth: true
            Layout.leftMargin: 4
            visible: page.description !== ""
            text: page.description
            color: SysTheme.fgDim
            font.family: SysTheme.font
            font.pixelSize: 13
            wrapMode: Text.Wrap
        }
        Item { implicitHeight: 10 }
    }
}
