import QtQuick
import qs.services
import qs.modules.common
import qs.modules.common.widgets

Loader {
    id: root
    property bool vertical: false
    property color color: Appearance.colors.colOnSurfaceVariant
    active: HyprlandXkb.layoutCodes.length > 1 || HyprlandXkb.capsLockOn
    visible: active

    function abbreviateLayoutCode(fullCode) {
        if (!fullCode) return "";
        return fullCode.split(':').map(layout => {
            const baseLayout = layout.split('-')[0];
            return baseLayout.slice(0, 4);
        }).join('\n');
    }

    sourceComponent: Item {
        implicitWidth: root.vertical ? null : contentLayout.implicitWidth
        implicitHeight: root.vertical ? contentLayout.implicitHeight : null

        Grid {
            id: contentLayout
            anchors.centerIn: parent
            columns: root.vertical ? 1 : 2
            rows: root.vertical ? 2 : 1
            spacing: 4

            Item {
                width: layoutCodeText.implicitWidth
                height: layoutCodeText.implicitHeight
                visible: HyprlandXkb.layoutCodes.length > 1
                
                StyledText {
                    id: layoutCodeText
                    horizontalAlignment: Text.AlignHCenter
                    text: abbreviateLayoutCode(HyprlandXkb.currentLayoutCode)
                    font.pixelSize: text.includes("\n") ? Appearance.font.pixelSize.smallie : Appearance.font.pixelSize.small
                    color: root.color
                    animateChange: true
                }
            }

            Item {
                width: capsLockText.implicitWidth
                height: capsLockText.implicitHeight
                visible: capsLockText.text !== ""
                
                StyledText {
                    id: capsLockText
                    horizontalAlignment: Text.AlignHCenter
                    text: HyprlandXkb.capsLockOn ? "Caps" : ""
                    font.pixelSize: layoutCodeText.font.pixelSize
                    color: root.color
                    animateChange: true
                }
            }
        }
    }
}
