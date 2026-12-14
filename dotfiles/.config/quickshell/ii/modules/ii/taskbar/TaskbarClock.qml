import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import qs.modules.ii.bar

// Windows-style two-line clock. Click → right sidebar (calendar, notifications).
RippleButton {
    id: root

    implicitWidth: clockColumn.implicitWidth + 12 * 2
    implicitHeight: Math.min(40, Appearance.sizes.baseBarHeight)

    buttonRadius: Appearance.rounding.small
    colBackground: ColorUtils.transparentize(Appearance.colors.colLayer1Hover, 1)
    colBackgroundHover: Appearance.colors.colLayer1Hover
    colRipple: Appearance.colors.colLayer1Active

    onPressed: GlobalStates.sidebarRightOpen = !GlobalStates.sidebarRightOpen

    ColumnLayout {
        id: clockColumn
        anchors.centerIn: parent
        spacing: -2

        StyledText {
            Layout.alignment: Qt.AlignRight
            font.pixelSize: Appearance.font.pixelSize.normal
            color: Appearance.colors.colOnLayer0
            text: DateTime.time
        }
        StyledText {
            Layout.alignment: Qt.AlignRight
            font.pixelSize: Appearance.font.pixelSize.smaller
            color: Appearance.colors.colOnLayer0
            text: DateTime.date
        }
    }

    MouseArea {
        id: hoverArea
        anchors.fill: parent
        hoverEnabled: !Config.options.bar.tooltips.clickToShow
        acceptedButtons: Qt.NoButton

        ClockWidgetPopup {
            hoverTarget: hoverArea
        }
    }
}
