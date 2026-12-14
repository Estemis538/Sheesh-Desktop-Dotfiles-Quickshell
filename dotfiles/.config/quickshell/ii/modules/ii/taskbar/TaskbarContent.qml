import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import qs.modules.ii.bar
import qs.modules.ii.dock

Item {
    id: root
    property real sidePadding: 6

    // Fit everything into narrow panels: shrink/hide the music widget first, then clip the apps
    readonly property real gap: 8
    readonly property real mediaWanted: Config.options.taskbar.mediaWidth
    readonly property real neededWithoutMedia: root.sidePadding * 2 + starButton.implicitWidth + resourcesGroup.implicitWidth + leftSection.spacing * 2
        + root.gap * 2 + centerRow.implicitWidth + rightSection.implicitWidth
    readonly property real mediaWidth: {
        const w = Math.min(root.mediaWanted, root.width - root.neededWithoutMedia);
        return w >= 100 ? w : 0;
    }

    // ───────────── LEFT: star (left sidebar) · music · resources ─────────────
    RowLayout {
        id: leftSection
        anchors {
            left: parent.left
            leftMargin: root.sidePadding
            top: parent.top
            bottom: parent.bottom
        }
        spacing: 4

        LeftSidebarButton {
            id: starButton
            Layout.alignment: Qt.AlignVCenter
            colBackground: ColorUtils.transparentize(Appearance.colors.colLayer1Hover, 1)
        }

        TaskbarGroup {
            Layout.alignment: Qt.AlignVCenter
            visible: root.mediaWidth > 0
            implicitWidth: root.mediaWidth
            Media {
                Layout.fillWidth: true
                Layout.fillHeight: true
            }
        }

        TaskbarGroup {
            id: resourcesGroup
            Layout.alignment: Qt.AlignVCenter
            Resources {
                Layout.fillHeight: true
            }
        }
    }

    // ───────────── CENTER: search/overview · apps ─────────────
    Item {
        id: centerSection
        anchors {
            top: parent.top
            bottom: parent.bottom
        }
        clip: width < centerRow.implicitWidth
        readonly property real minX: leftSection.x + leftSection.width + root.gap
        readonly property real maxRight: rightSection.x - root.gap
        width: Math.max(0, Math.min(centerRow.implicitWidth, maxRight - minX))
        // Centered like Windows 11; falls back to following the left section if it would overlap
        x: {
            const centered = (root.width - width) / 2;
            if (!Config.options.taskbar.centerApps)
                return minX;
            return Math.max(minX, Math.min(centered, maxRight - width));
        }
        Behavior on x {
            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
        }

        Row {
            id: centerRow
            anchors {
                top: parent.top
                bottom: parent.bottom
            }
            spacing: 2

            RippleButton {
                id: searchButton
                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: root.height - 12
                implicitHeight: root.height - 12
                buttonRadius: Appearance.rounding.small
                colBackground: ColorUtils.transparentize(Appearance.colors.colLayer1Hover, 1)
                colBackgroundHover: Appearance.colors.colLayer1Hover
                colRipple: Appearance.colors.colLayer1Active
                toggled: GlobalStates.overviewOpen
                onClicked: GlobalStates.overviewOpen = !GlobalStates.overviewOpen
                contentItem: MaterialSymbol {
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: "search"
                    iconSize: Appearance.font.pixelSize.huge
                    color: searchButton.toggled ? Appearance.m3colors.m3onPrimary : Appearance.colors.colOnLayer0
                }
            }

            // Same as pressing Win alone: toggles the hyprtasking overview
            RippleButton {
                id: tasksButton
                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: root.height - 12
                implicitHeight: root.height - 12
                buttonRadius: Appearance.rounding.small
                colBackground: ColorUtils.transparentize(Appearance.colors.colLayer1Hover, 1)
                colBackgroundHover: Appearance.colors.colLayer1Hover
                colRipple: Appearance.colors.colLayer1Active
                onClicked: Quickshell.execDetached(["hyprctl", "eval", "if hyprtaskingToggleAll then hyprtaskingToggleAll() end"])
                contentItem: MaterialSymbol {
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: "grid_view"
                    iconSize: Appearance.font.pixelSize.huge
                    color: Appearance.colors.colOnLayer0
                }
            }

            DockApps {
                id: dockApps
                height: root.height
                fitButtonsToHeight: true
                // DockApps adds Hyprland gaps to its insets (it was made for the floating dock)
                buttonPadding: Math.max(0, (root.height - 36) / 2 - Appearance.sizes.hyprlandGapsOut)
            }
        }
    }

    // ───────────── RIGHT: tray · indicators · battery · clock ─────────────
    RowLayout {
        id: rightSection
        anchors {
            right: parent.right
            rightMargin: root.sidePadding
            top: parent.top
            bottom: parent.bottom
        }
        spacing: 4

        SysTray {
            Layout.fillHeight: true
            Layout.fillWidth: false
            invertSide: true
        }

        TaskbarIndicators {
            Layout.alignment: Qt.AlignVCenter
        }

        BatteryIndicator {
            visible: Battery.available
            Layout.alignment: Qt.AlignVCenter
            Layout.leftMargin: 4
            Layout.rightMargin: 4
            Layout.fillHeight: true
        }

        TaskbarClock {
            Layout.alignment: Qt.AlignVCenter
        }
    }
}
