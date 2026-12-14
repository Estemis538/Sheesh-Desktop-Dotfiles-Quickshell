pragma ComponentBehavior: Bound
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import Quickshell

// Right-click menu for desktop widgets (same look as the desktop menu)
Item {
    id: root
    visible: false
    z: 9999
    width: menuBackground.width
    height: menuBackground.height

    property string widgetName: ""
    readonly property var cfg: widgetName ? Config.options.background.widgets[widgetName] : null

    readonly property var titles: ({
        "screenTime": "Экранное время",
        "obsidianNotes": "Заметки Obsidian",
        "clock": "Часы",
        "weather": "Погода",
        "music": "Музыка",
        "musicWaves": "Музыкальные волны",
        "desktopHub": "Хаб",
    })

    function openFor(name, px, py) {
        root.widgetName = name;
        // keep the menu on screen
        const pw = root.parent?.width ?? 0;
        const ph = root.parent?.height ?? 0;
        root.x = Math.max(0, Math.min(px, pw - menuBackground.width - 4));
        root.y = Math.max(0, Math.min(py, ph - menuBackground.height - 4));
        root.visible = true;
    }
    function close() {
        root.visible = false;
    }

    // Click outside to close
    MouseArea {
        parent: root.parent
        anchors.fill: parent
        visible: root.visible
        z: root.z - 1
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: root.close()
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

            StyledText {
                Layout.leftMargin: 12
                Layout.topMargin: 4
                Layout.bottomMargin: 2
                text: root.titles[root.widgetName] ?? root.widgetName
                font.pixelSize: 12
                color: Appearance.colors.colSubtext
            }

            DesktopContextMenuItem {
                menuIconName: "visibility_off"
                menuLabel: "Скрыть виджет"
                onItemClicked: {
                    if (root.cfg) root.cfg.enable = false;
                    root.close();
                }
            }

            DesktopContextMenuItem {
                visible: root.cfg?.draggable !== undefined
                menuIconName: root.cfg?.draggable ? "lock" : "open_with"
                menuLabel: root.cfg?.draggable ? "Закрепить на месте" : "Разрешить перетаскивание"
                onItemClicked: {
                    if (root.cfg) root.cfg.draggable = !root.cfg.draggable;
                    root.close();
                }
            }

            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 1
                Layout.leftMargin: 8; Layout.rightMargin: 8
                color: Appearance.colors.colLayer2
            }

            DesktopContextMenuItem {
                menuIconName: "widgets"
                menuLabel: "Менеджер виджетов"
                onItemClicked: {
                    Quickshell.execDetached(["bash", "-c", "~/.config/quickshell/open-widget-manager.sh"]);
                    root.close();
                }
            }
        }
    }
}
