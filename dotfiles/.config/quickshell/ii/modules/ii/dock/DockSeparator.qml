import qs.modules.common
import QtQuick
import QtQuick.Layouts

Rectangle {
    property bool isVertical: false
    property real separatorPadding: 5

    Layout.topMargin:    isVertical ? 2 : (Appearance.sizes.elevationMargin + separatorPadding + Appearance.rounding.normal)
    Layout.bottomMargin: isVertical ? 2 : (Appearance.sizes.hyprlandGapsOut + separatorPadding + Appearance.rounding.normal)
    Layout.leftMargin:   isVertical ? (Appearance.sizes.elevationMargin + separatorPadding + Appearance.rounding.normal) : 2
    Layout.rightMargin:  isVertical ? (Appearance.sizes.hyprlandGapsOut  + separatorPadding + Appearance.rounding.normal) : 2
    Layout.fillHeight: !isVertical
    Layout.fillWidth:  isVertical
    implicitWidth:  isVertical ? 50 : 1
    implicitHeight: isVertical ? 1  : 50
    color: Appearance.colors.colOutlineVariant
}