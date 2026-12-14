import qs.modules.common
import qs.modules.common.widgets
import QtQuick

/**
 * A small standalone icon button for TextCanvas's action row (copy/paste/clear...).
 * Deliberately NOT a GroupButton: GroupButton expects to live inside a ButtonGroup
 * to be positioned and sized correctly, and previously ended up added to the wrong
 * property of the ButtonGroup, so the buttons overlapped each other and were
 * effectively unclickable. This button works standalone, with no such pitfall.
 */
RippleButton {
    id: root

    // Named materialIcon (not "icon") since AbstractButton already has a final "icon" property
    property string materialIcon: ""

    implicitWidth: 30
    implicitHeight: 30
    buttonRadius: Appearance.rounding.small
    colBackground: Appearance.colors.colLayer1
    colBackgroundHover: Appearance.colors.colLayer1Hover

    contentItem: MaterialSymbol {
        anchors.centerIn: parent
        iconSize: Appearance.font.pixelSize.larger
        text: root.materialIcon
        color: root.enabled ? Appearance.colors.colOnLayer1 : Appearance.colors.colSubtext
    }

}
