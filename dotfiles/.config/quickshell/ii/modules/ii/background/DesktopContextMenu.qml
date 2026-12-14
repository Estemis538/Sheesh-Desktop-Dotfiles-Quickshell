pragma ComponentBehavior: Bound
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland

Item {
    id: root
    visible: false
    z: 9999
    width: menuBackground.width
    height: menuBackground.height

    function open() {
        root.visible = true
        gridSubmenu.visible = false
        depthSubmenu.visible = false
    }
    function close() {
        root.visible = false
        gridSubmenu.visible = false
    }

    signal createShortcutRequested()
    signal createGroupRequested()

    // Click outside to close
    MouseArea {
        parent: root.parent
        anchors.fill: parent
        visible: root.visible
        z: root.z - 1
        onClicked: root.close()
        acceptedButtons: Qt.LeftButton | Qt.RightButton
    }

    readonly property real bgOpacity: Config.options.background.contextMenus?.desktopOpacity ?? 1

    StyledRectangularShadow {
        target: menuBackground
        opacity: menuBackground.opacity * root.bgOpacity
    }

    Rectangle {
        id: menuBackground
        width: contentColumn.implicitWidth + 16
        height: contentColumn.implicitHeight + 16
        // Near-black at 100%, fades to fully transparent as the slider goes down
        color: Qt.rgba(0.065, 0.065, 0.08, root.bgOpacity)
        radius: Appearance.rounding.small

        scale: root.visible ? 1 : 0.92
        opacity: root.visible ? 1 : 0
        transformOrigin: Item.TopLeft
        Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

        ColumnLayout {
            id: contentColumn
            anchors.centerIn: parent
            spacing: 2

            DesktopContextMenuItem {
                menuIconName: "terminal"
                menuLabel: "Открыть терминал"
                onItemClicked: {
                    Quickshell.execDetached(["bash", "-c", Config.options.apps.terminal])
                    root.close()
                }
            }

            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 1
                Layout.leftMargin: 8; Layout.rightMargin: 8
                color: Appearance.colors.colLayer2
            }

            DesktopContextMenuItem {
                menuIconName: "refresh"
                menuLabel: "Обновить"
                onItemClicked: {
                    Quickshell.execDetached(["bash", "-c", "hyprctl reload && pkill qs; qs -c ii &"])
                    root.close()
                }
            }

            DesktopContextMenuItem {
                menuIconName: "wallpaper"
                menuLabel: "Сменить обои"
                onItemClicked: {
                    Hyprland.dispatch("hl.dsp.global(\"quickshell:wallpaperSelectorToggle\")")
                    root.close()
                }
            }

            DesktopContextMenuItem {
                menuIconName: "widgets"
                menuLabel: "Менеджер виджетов"
                onItemClicked: {
                    Quickshell.execDetached(["bash", "-c", "~/.config/quickshell/open-widget-manager.sh"])
                    root.close()
                }
            }

            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 1
                Layout.leftMargin: 8; Layout.rightMargin: 8
                color: Appearance.colors.colLayer2
            }

            DesktopContextMenuItem {
                menuIconName: "add_link"
                menuLabel: "Создать ярлык…"
                onItemClicked: {
                    root.createShortcutRequested()
                    root.close()
                }
            }

            DesktopContextMenuItem {
                visible: DesktopShortcuts.showShortcuts
                menuIconName: "create_new_folder"
                menuLabel: "Создать папку приложений"
                onItemClicked: {
                    root.createGroupRequested()
                    root.close()
                }
            }

            DesktopContextMenuItem {
                visible: DesktopShortcuts.showShortcuts && !DesktopShortcuts.showTrash
                menuIconName: "delete"
                menuLabel: "Показать корзину"
                onItemClicked: {
                    DesktopShortcuts.setShowTrash(true)
                    root.close()
                }
            }

            DesktopContextMenuItem {
                readonly property bool hidden: Config.options.background.hideDesktop
                menuIconName: hidden ? "visibility" : "hide_image"
                menuLabel: hidden ? "Показать всё" : "Скрыть всё"
                onItemClicked: {
                    Config.options.background.hideDesktop = !hidden
                    root.close()
                }
            }

            DesktopContextMenuItem {
                visible: !Config.options.background.hideDesktop
                menuIconName: DesktopShortcuts.showShortcuts ? "visibility_off" : "visibility"
                menuLabel: DesktopShortcuts.showShortcuts ? "Скрыть ярлыки" : "Показать ярлыки"
                onItemClicked: {
                    DesktopShortcuts.setShowShortcuts(!DesktopShortcuts.showShortcuts)
                    root.close()
                }
            }

            // Icon size - single button with submenu arrow
            Item {
                id: gridSizeRow
                visible: DesktopShortcuts.showShortcuts
                Layout.fillWidth: true
                implicitHeight: 38
                implicitWidth: 260

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 2
                    radius: Appearance.rounding.small
                    color: gridHover.containsMouse ? Appearance.colors.colLayer1Hover : "transparent"
                    Behavior on color { ColorAnimation { duration: 100 } }
                }

                MouseArea {
                    id: gridHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        gridSubmenu.visible = !gridSubmenu.visible
                    }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 10

                    MaterialSymbol {
                        text: "photo_size_select_large"
                        iconSize: Appearance.font.pixelSize.large
                        color: Appearance.colors.colOnLayer1
                        Layout.alignment: Qt.AlignVCenter
                    }

                    StyledText {
                        text: "Размер значков"
                        Layout.fillWidth: true
                        color: Appearance.colors.colOnLayer1
                        font.pixelSize: Appearance.font.pixelSize.small
                    }

                    MaterialSymbol {
                        text: gridSubmenu.visible ? "expand_less" : "chevron_right"
                        iconSize: Appearance.font.pixelSize.large
                        color: Appearance.colors.colOnLayer1
                        Layout.alignment: Qt.AlignVCenter
                    }
                }
            }

            // Submenu for icon sizes - inline
            ColumnLayout {
                id: gridSubmenu
                visible: false
                spacing: 2
                Layout.fillWidth: true
                Layout.leftMargin: 16

                Repeater {
                    model: DesktopShortcuts.sizePresets
                    delegate: Item {
                        id: sizeRow
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        implicitHeight: 34
                        implicitWidth: 240

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 2
                            radius: Appearance.rounding.small
                            color: rowHover.containsMouse ? Appearance.colors.colLayer1Hover : "transparent"
                            Behavior on color { ColorAnimation { duration: 100 } }
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 8

                            MaterialSymbol {
                                text: DesktopShortcuts.iconSize === sizeRow.index ? "radio_button_checked" : "radio_button_unchecked"
                                iconSize: Appearance.font.pixelSize.normal
                                color: DesktopShortcuts.iconSize === sizeRow.index
                                    ? Appearance.colors.colPrimary
                                    : Appearance.colors.colOnLayer1
                                Layout.alignment: Qt.AlignVCenter
                            }

                            StyledText {
                                text: sizeRow.modelData.label + "  ·  " + sizeRow.modelData.icon + " px"
                                color: Appearance.colors.colOnLayer1
                                font.pixelSize: Appearance.font.pixelSize.small
                            }
                        }

                        MouseArea {
                            id: rowHover
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                DesktopShortcuts.setIconSize(sizeRow.index)
                                gridSubmenu.visible = false
                                root.close()
                            }
                        }
                    }
                }
            }

            // Depth Effect presets
            Item {
                visible: DepthPresets.presets.length > 0
                Layout.fillWidth: true
                implicitHeight: 38
                implicitWidth: 260

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 2
                    radius: Appearance.rounding.small
                    color: depthHover.containsMouse ? Appearance.colors.colLayer1Hover : "transparent"
                    Behavior on color { ColorAnimation { duration: 100 } }
                }
                MouseArea {
                    id: depthHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: depthSubmenu.visible = !depthSubmenu.visible
                }
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 10
                    MaterialSymbol {
                        text: "layers"
                        iconSize: Appearance.font.pixelSize.large
                        color: Appearance.colors.colOnLayer1
                        Layout.alignment: Qt.AlignVCenter
                    }
                    StyledText {
                        text: "Обои с эффектом"
                        Layout.fillWidth: true
                        color: Appearance.colors.colOnLayer1
                        font.pixelSize: Appearance.font.pixelSize.small
                    }
                    MaterialSymbol {
                        text: depthSubmenu.visible ? "expand_less" : "chevron_right"
                        iconSize: Appearance.font.pixelSize.large
                        color: Appearance.colors.colOnLayer1
                        Layout.alignment: Qt.AlignVCenter
                    }
                }
            }

            ColumnLayout {
                id: depthSubmenu
                visible: false
                spacing: 2
                Layout.fillWidth: true
                Layout.leftMargin: 16

                Repeater {
                    model: [...DepthPresets.presets, { id: "__off", name: "Выключить эффект" }]
                    delegate: Item {
                        id: depthRow
                        required property var modelData
                        readonly property bool isOff: modelData.id === "__off"
                        readonly property bool current: isOff
                            ? !Config.options.background.depthEffect.enable
                            : (Config.options.background.depthEffect.enable && Config.options.background.depthEffect.activePreset === modelData.id)
                        Layout.fillWidth: true
                        implicitHeight: 34
                        implicitWidth: 240

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 2
                            radius: Appearance.rounding.small
                            color: depthRowHover.containsMouse ? Appearance.colors.colLayer1Hover : "transparent"
                            Behavior on color { ColorAnimation { duration: 100 } }
                        }
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 8
                            MaterialSymbol {
                                text: depthRow.isOff ? "block" : (depthRow.current ? "radio_button_checked" : "radio_button_unchecked")
                                iconSize: Appearance.font.pixelSize.normal
                                color: depthRow.current ? Appearance.colors.colPrimary : Appearance.colors.colOnLayer1
                                Layout.alignment: Qt.AlignVCenter
                            }
                            StyledText {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: depthRow.modelData.name
                                color: Appearance.colors.colOnLayer1
                                font.pixelSize: Appearance.font.pixelSize.small
                            }
                        }
                        MouseArea {
                            id: depthRowHover
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (depthRow.isOff)
                                    Config.options.background.depthEffect.enable = false;
                                else
                                    DepthPresets.apply(depthRow.modelData);
                                depthSubmenu.visible = false;
                                root.close();
                            }
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 1
                Layout.leftMargin: 8; Layout.rightMargin: 8
                color: Appearance.colors.colLayer2
            }

            DesktopContextMenuItem {
                menuIconName: "tab_close"
                menuLabel: "Закрыть все окна"
                onItemClicked: {
                    Quickshell.execDetached(["bash", "-c", "hyprctl clients -j | jq -r '.[] | select(.class != \"\" and .class != \"quickshell\" and .class != \"qs\" and .class != \"Hyprland\") | .address' | xargs -I {} hyprctl dispatch closewindow address:{}"])
                    root.close()
                }
            }

            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 1
                Layout.leftMargin: 8; Layout.rightMargin: 8
                color: Appearance.colors.colLayer2
            }

            DesktopContextMenuItem {
                menuIconName: "palette"
                menuLabel: "Настройки внешнего вида"
                onItemClicked: {
                    Quickshell.execDetached(["bash", "-c", "XDG_CURRENT_DESKTOP=gnome qs -p ~/.config/quickshell/ii/settings.qml || systemsettings || gnome-control-center || better-control"])
                    root.close()
                }
            }

            DesktopContextMenuItem {
                menuIconName: "monitoring"
                menuLabel: "Диспетчер задач"
                onItemClicked: {
                    Quickshell.execDetached(["missioncenter"])
                    root.close()
                }
            }
        }
    }
}
