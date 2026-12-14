pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * Opened app folder (phone-style): dimmed desktop + a centered panel.
 *  - click an app = launch it (folder closes)
 *  - drag an app inside the panel = reorder, drag it outside = put it back on the desktop
 *  - right click an app = menu (open / move to desktop / edit / delete)
 *  - click the title = rename the folder
 * Lives in the background window, above the icon layer; `iconLayer` gives grid mapping.
 */
Item {
    id: root

    property var iconLayer: null
    property string groupId: ""
    readonly property bool shown: groupId !== ""
    readonly property var group: {
        DesktopShortcuts.revision;
        return shown ? DesktopShortcuts.find(groupId) : null;
    }
    readonly property var items: {
        DesktopShortcuts.revision;
        return shown ? DesktopShortcuts.childrenOf(groupId) : [];
    }

    readonly property int cellW: DesktopShortcuts.cellW
    readonly property int cellH: DesktopShortcuts.cellH
    readonly property int columns: Math.max(3, Math.min(5, Math.ceil(Math.sqrt(Math.max(1, items.length)))))
    readonly property real opacityCfg: Config.options.background.contextMenus?.desktopOpacity ?? 1

    property string menuSid: ""
    property string draggingSid: ""

    function open(gid) {
        menuSid = "";
        groupId = gid;
        root.forceActiveFocus();
    }
    function close() {
        if (titleInput.activeFocus) commitTitle();
        menuSid = "";
        draggingSid = "";
        groupId = "";
        iconLayer?.forceActiveFocus();
    }
    function commitTitle() {
        if (group && titleInput.text.trim() !== "" && titleInput.text.trim() !== group.name)
            DesktopShortcuts.rename(groupId, titleInput.text);
    }

    // The group was deleted from elsewhere
    onGroupChanged: if (shown && !group) close()

    anchors.fill: parent
    visible: shown || backdrop.opacity > 0
    enabled: shown
    focus: shown
    z: 9000

    Keys.onEscapePressed: event => { root.close(); event.accepted = true; }

    // Dimmed desktop; click = close
    Rectangle {
        id: backdrop
        anchors.fill: parent
        color: "black"
        opacity: root.shown ? 0.35 : 0
        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: root.close()
        }
    }

    StyledRectangularShadow {
        target: panel
        opacity: panel.opacity
    }

    Rectangle {
        id: panel
        readonly property int gridW: root.columns * root.cellW
        width: gridW + 48
        height: content.implicitHeight + 40
        anchors.centerIn: parent
        radius: Appearance.rounding.large
        color: Qt.rgba(0.065, 0.065, 0.08, Math.max(0.55, root.opacityCfg))
        opacity: root.shown ? 1 : 0
        scale: root.shown ? 1 : 0.9
        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }

        // Swallow clicks on the panel background (don't close)
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: { root.menuSid = ""; if (titleInput.activeFocus) { root.commitTitle(); root.forceActiveFocus(); } }
        }

        ColumnLayout {
            id: content
            anchors.top: parent.top
            anchors.topMargin: 20
            anchors.horizontalCenter: parent.horizontalCenter
            width: panel.gridW
            spacing: 14

            // Editable title
            Item {
                Layout.fillWidth: true
                implicitHeight: 40
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(parent.width, titleInput.contentWidth + 56)
                    height: parent.height
                    radius: height / 2
                    color: titleInput.activeFocus ? Qt.rgba(1, 1, 1, 0.12) : (titleHover.containsMouse ? Qt.rgba(1, 1, 1, 0.07) : "transparent")
                    border.width: titleInput.activeFocus ? 1 : 0
                    border.color: Appearance.colors.colPrimary
                }
                TextInput {
                    id: titleInput
                    anchors.centerIn: parent
                    width: parent.width - 56
                    horizontalAlignment: TextInput.AlignHCenter
                    text: root.group?.name ?? ""
                    color: "white"
                    font.family: Appearance.font.family.main
                    font.pixelSize: 20
                    font.weight: Font.DemiBold
                    selectByMouse: true
                    selectionColor: Appearance.colors.colPrimary
                    maximumLength: 60
                    onAccepted: { root.commitTitle(); root.forceActiveFocus(); }
                    Keys.onEscapePressed: event => { text = root.group?.name ?? ""; root.forceActiveFocus(); event.accepted = true; }
                }
                MaterialSymbol {
                    anchors.verticalCenter: parent.verticalCenter
                    x: (parent.width + Math.min(parent.width, titleInput.contentWidth + 56)) / 2 - 30
                    visible: !titleInput.activeFocus && (titleHover.containsMouse)
                    text: "edit"
                    iconSize: 16
                    color: Qt.rgba(1, 1, 1, 0.6)
                }
                MouseArea {
                    id: titleHover
                    anchors.fill: parent
                    hoverEnabled: true
                    visible: !titleInput.activeFocus
                    cursorShape: Qt.IBeamCursor
                    onClicked: { titleInput.forceActiveFocus(); titleInput.selectAll(); }
                }
            }

            // Apps
            Item {
                id: gridArea
                Layout.fillWidth: true
                implicitHeight: Math.max(1, Math.ceil(root.items.length / root.columns)) * root.cellH

                Text {
                    anchors.centerIn: parent
                    visible: root.items.length === 0
                    width: parent.width - 20
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: "Папка пуста.\nПеретащите сюда ярлыки с рабочего стола."
                    color: Qt.rgba(1, 1, 1, 0.6)
                    font.family: Appearance.font.family.main
                    font.pixelSize: 13
                }

                Repeater {
                    model: root.items
                    delegate: Item {
                        id: cell
                        required property var modelData
                        required property int index
                        readonly property bool dragged: root.draggingSid === modelData.sid
                        x: (index % root.columns) * root.cellW
                        y: Math.floor(index / root.columns) * root.cellH
                        width: root.cellW
                        height: root.cellH
                        z: dragged ? 100 : 1
                        Behavior on x { enabled: !cell.dragged; NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                        Behavior on y { enabled: !cell.dragged; NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

                        DesktopIcon {
                            itemKind: cell.modelData.kind
                            iconSpec: cell.modelData.icon
                            itemTarget: cell.modelData.target
                            label: cell.modelData.name
                            hovered: cellArea.containsMouse && !cell.dragged
                            selected: root.menuSid === cell.modelData.sid
                            dragActive: cell.dragged
                            dragDX: cellArea.dx
                            dragDY: cellArea.dy
                        }

                        MouseArea {
                            id: cellArea
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            preventStealing: true
                            cursorShape: cell.dragged ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                            property real px: 0
                            property real py: 0
                            property real dx: 0
                            property real dy: 0

                            onPressed: mouse => { px = mouse.x; py = mouse.y; dx = 0; dy = 0; }
                            onPositionChanged: mouse => {
                                if (!(mouse.buttons & Qt.LeftButton)) return;
                                const ddx = mouse.x - px, ddy = mouse.y - py;
                                if (!cell.dragged && ddx * ddx + ddy * ddy > 36) {
                                    root.menuSid = "";
                                    root.draggingSid = cell.modelData.sid;
                                }
                                if (cell.dragged) { dx = ddx; dy = ddy; }
                            }
                            onReleased: mouse => {
                                if (!cell.dragged || mouse.button !== Qt.LeftButton) return;
                                const sid = cell.modelData.sid;
                                const inPanel = cellArea.mapToItem(panel, mouse.x, mouse.y);
                                root.draggingSid = "";
                                const ok = inPanel.x >= 0 && inPanel.y >= 0 && inPanel.x <= panel.width && inPanel.y <= panel.height;
                                if (ok) {
                                    // Reorder inside the folder
                                    const g = cellArea.mapToItem(gridArea, mouse.x, mouse.y);
                                    const c = Math.max(0, Math.min(root.columns - 1, Math.floor(g.x / root.cellW)));
                                    const r = Math.max(0, Math.floor(g.y / root.cellH));
                                    DesktopShortcuts.reorderInGroup(root.groupId, sid, r * root.columns + c);
                                } else if (root.iconLayer) {
                                    // Dropped outside: back onto the desktop under the cursor
                                    const p = cellArea.mapToItem(root.iconLayer, mouse.x, mouse.y);
                                    const cellPos = root.iconLayer.cellAt(p.x, p.y);
                                    DesktopShortcuts.removeFromGroup(sid, cellPos.col, cellPos.row);
                                }
                                dx = 0; dy = 0;
                            }
                            onClicked: mouse => {
                                if (mouse.button === Qt.RightButton) {
                                    root.menuSid = root.menuSid === cell.modelData.sid ? "" : cell.modelData.sid;
                                    const p = cellArea.mapToItem(root, mouse.x, mouse.y);
                                    itemMenu.x = Math.min(p.x, root.width - itemMenu.width - 8);
                                    itemMenu.y = Math.min(p.y, root.height - itemMenu.height - 8);
                                    return;
                                }
                                if (cell.dragged) return;
                                DesktopShortcuts.launch(cell.modelData.sid);
                                root.close();
                            }
                        }
                    }
                }
            }
        }
    }

    // Right-click menu for an app inside the folder
    Rectangle {
        id: itemMenu
        visible: root.menuSid !== ""
        width: menuCol.implicitWidth + 16
        height: menuCol.implicitHeight + 16
        radius: Appearance.rounding.small
        color: Qt.rgba(0.065, 0.065, 0.08, Math.max(0.85, Config.options.background.contextMenus?.shortcutOpacity ?? 1))
        z: 200

        ColumnLayout {
            id: menuCol
            anchors.centerIn: parent
            spacing: 2
            DesktopContextMenuItem {
                menuIconName: "open_in_new"
                menuLabel: "Открыть"
                onItemClicked: { DesktopShortcuts.launch(root.menuSid); root.close(); }
            }
            DesktopContextMenuItem {
                menuIconName: "move_up"
                menuLabel: "Убрать на рабочий стол"
                onItemClicked: { const s = root.menuSid; root.menuSid = ""; DesktopShortcuts.removeFromGroup(s); }
            }
            DesktopContextMenuItem {
                menuIconName: "edit"
                menuLabel: "Изменить…"
                onItemClicked: { DesktopShortcuts.openEditor(root.menuSid); root.close(); }
            }
            DesktopContextMenuItem {
                menuIconName: "delete"
                menuLabel: "Удалить"
                onItemClicked: { const s = root.menuSid; root.menuSid = ""; DesktopShortcuts.removeMany([s]); }
            }
        }
    }
}
