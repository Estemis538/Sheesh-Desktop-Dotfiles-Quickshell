import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

/**
 * One "bento" cell of the Desktop Hub. A rounded card with its own
 * icon+title header and a content slot. Tiles are sized by the surrounding
 * GridLayout (Layout.row/column/rowSpan/columnSpan set on each Tile), not by
 * their content, so the widget can freely mix square and elongated tiles
 * instead of one long list of same-width blocks.
 *
 * Each tile takes an accentColor (derived from the active theme, see
 * DesktopHubWidget.qml) tinted lightly into its own background, so the bento
 * grid reads as a set of distinct sections instead of one flat gray panel -
 * kept light on purpose so the icon/label/content stay readable on top.
 */
Rectangle {
    id: root
    default property alias content: contentSlot.data
    property string icon: ""
    property string label: ""
    property color accentColor: Appearance.colors.colPrimary

    radius: Appearance.rounding.normal
    // ColorUtils.mix(a, b, percentage) = percentage*a + (1-percentage)*b, so
    // this stays mostly the normal layer color with just a light wash of the
    // accent - a full-strength accentColor fill would swallow the icon/text.
    color: ColorUtils.mix(root.accentColor, Appearance.colors.colLayer1, 0.18)
    border.color: ColorUtils.transparentize(Appearance.colors.colOnLayer0, 0.9)
    border.width: 1
    clip: true

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            MaterialSymbol {
                text: root.icon
                iconSize: Appearance.font.pixelSize.small
                color: root.accentColor
            }
            StyledText {
                text: root.label
                font.family: Appearance.font.family.title
                font.pixelSize: Appearance.font.pixelSize.smaller
                font.weight: Font.Bold
                font.capitalization: Font.AllUppercase
                color: ColorUtils.mix(root.accentColor, Appearance.colors.colOnLayer0, 0.55)
            }
            Item { Layout.fillWidth: true }
        }

        Item {
            id: contentSlot
            Layout.fillWidth: true
            Layout.fillHeight: true
        }
    }
}
