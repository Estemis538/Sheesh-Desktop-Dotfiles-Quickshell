pragma ComponentBehavior: Bound
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import ".."

// Right-click menu for one or more selected desktop icons.
Item {
    id: root
    visible: false
    z: 10000
    width: menuBackground.width
    height: menuBackground.height

    property var iconLayer: null            // DesktopIconLayer
    property var targetIds: []
    readonly property bool single: targetIds.length === 1
    readonly property var firstItem: {
        DesktopShortcuts.count; // re-evaluate when the model changes
        return targetIds.length ? DesktopShortcuts.find(targetIds[0]) : null;
    }
    readonly property bool isGroup: single && firstItem !== null && firstItem.kind === "group"
    readonly property bool isTrash: single && firstItem !== null && firstItem.kind === "trash"
    readonly property bool anyNonGroup: {
        DesktopShortcuts.count;
        return targetIds.some(id => !["group", "trash"].includes(DesktopShortcuts.find(id)?.kind));
    }
    readonly property bool hasLocation: single && firstItem !== null && (firstItem.kind === "file" || firstItem.kind === "folder")

    // Which way the menu grew from the cursor (for the open animation's origin)
    property bool openUp: false
    property bool openLeft: false

    function openAt(mx, my, parentItem) {
        const p = parentItem.mapToItem(root.parent, mx, my);
        // Usable area = screen minus the bar/dock space Hyprland reserves [left, top, right, bottom]
        const r = root.iconLayer?.reserved ?? [0, 0, 0, 0];
        const gap = 6;
        const minX = (r[0] ?? 0) + gap, minY = (r[1] ?? 0) + gap;
        const maxX = root.parent.width - (r[2] ?? 0) - gap;
        const maxY = root.parent.height - (r[3] ?? 0) - gap;
        const w = menuBackground.width, h = menuBackground.height;
        // Not enough room below / to the right of the cursor → open upwards / to the left
        root.openUp = p.y + h > maxY && p.y - h >= minY;
        root.openLeft = p.x + w > maxX && p.x - w >= minX;
        const x = root.openLeft ? p.x - w : p.x;
        const y = root.openUp ? p.y - h : p.y;
        root.x = Math.max(minX, Math.min(x, maxX - w));
        root.y = Math.max(minY, Math.min(y, maxY - h));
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
        onClicked: root.close()
        acceptedButtons: Qt.LeftButton | Qt.RightButton
    }

    readonly property real bgOpacity: Config.options.background.contextMenus?.shortcutOpacity ?? 1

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
        transformOrigin: root.openUp ? (root.openLeft ? Item.BottomRight : Item.BottomLeft)
                                     : (root.openLeft ? Item.TopRight : Item.TopLeft)
        Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

        ColumnLayout {
            id: contentColumn
            anchors.centerIn: parent
            spacing: 2

            DesktopContextMenuItem {
                menuIconName: "open_in_new"
                menuLabel: root.single ? "Открыть" : `Открыть (${root.targetIds.length})`
                onItemClicked: {
                    root.iconLayer?.open(root.targetIds);
                    root.close();
                }
            }

            DesktopContextMenuItem {
                visible: root.hasLocation
                menuIconName: "folder_open"
                menuLabel: "Открыть расположение"
                onItemClicked: {
                    DesktopShortcuts.openLocation(root.targetIds[0]);
                    root.close();
                }
            }

            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 1; Layout.leftMargin: 8; Layout.rightMargin: 8; color: Appearance.colors.colLayer2
            }

            DesktopContextMenuItem {
                visible: root.isTrash
                menuIconName: "delete_forever"
                menuLabel: DesktopShortcuts.trashCount > 0 ? `Очистить корзину (${DesktopShortcuts.trashCount})` : "Корзина пуста"
                enabled: DesktopShortcuts.trashCount > 0
                opacity: enabled ? 1 : 0.5
                onItemClicked: {
                    DesktopShortcuts.emptyTrash();
                    root.close();
                }
            }

            DesktopContextMenuItem {
                visible: root.isTrash
                menuIconName: "visibility_off"
                menuLabel: "Убрать корзину с рабочего стола"
                onItemClicked: {
                    DesktopShortcuts.setShowTrash(false);
                    root.close();
                }
            }

            DesktopContextMenuItem {
                visible: root.isGroup
                menuIconName: "folder_off"
                menuLabel: "Расформировать папку"
                onItemClicked: {
                    DesktopShortcuts.ungroup(root.targetIds[0]);
                    root.close();
                }
            }

            DesktopContextMenuItem {
                visible: root.single && !root.isGroup && !root.isTrash
                menuIconName: "edit"
                menuLabel: "Изменить…"
                onItemClicked: {
                    DesktopShortcuts.openEditor(root.targetIds[0]);
                    root.close();
                }
            }

            DesktopContextMenuItem {
                visible: root.single
                menuIconName: "drive_file_rename_outline"
                menuLabel: "Переименовать"
                onItemClicked: {
                    const sid = root.targetIds[0];
                    root.close();
                    root.iconLayer?.startRename(sid);
                }
            }

            DesktopContextMenuItem {
                visible: root.anyNonGroup
                menuIconName: "content_copy"
                menuLabel: "Копировать"
                onItemClicked: {
                    for (const id of root.targetIds) DesktopShortcuts.duplicate(id);
                    root.close();
                }
            }

            DesktopContextMenuItem {
                menuIconName: DesktopShortcuts.showBadges ? "visibility_off" : "visibility"
                menuLabel: DesktopShortcuts.showBadges ? "Скрыть значки ярлыков" : "Показать значки ярлыков"
                onItemClicked: {
                    DesktopShortcuts.setShowBadges(!DesktopShortcuts.showBadges);
                    root.close();
                }
            }

            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 1; Layout.leftMargin: 8; Layout.rightMargin: 8; color: Appearance.colors.colLayer2
            }

            DesktopContextMenuItem {
                visible: !root.isTrash
                menuIconName: "delete"
                menuLabel: root.isGroup ? "Удалить папку с ярлыками" : root.single ? "Удалить" : `Удалить (${root.targetIds.length})`
                onItemClicked: {
                    DesktopShortcuts.removeMany(root.targetIds);
                    root.close();
                }
            }
        }
    }
}
