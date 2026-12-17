pragma ComponentBehavior: Bound
import qs.services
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

    property string screenName: ""
    property string widgetName: ""          // desktop widget id ("clock", "photo_<id>", ...)
    readonly property bool isPhoto: widgetName.startsWith("photo_")
    readonly property string photoId: isPhoto ? widgetName.substring(6) : ""
    readonly property var photo: isPhoto ? DesktopWidgets.photoById(photoId) : null
    readonly property bool isInst: widgetName.startsWith("w_")
    readonly property string instId: isInst ? widgetName.substring(2) : ""
    readonly property var inst: isInst ? DesktopWidgets.instanceById(instId) : null
    readonly property var instInfo: inst ? DesktopWidgets.typeInfo(inst.type) : null
    readonly property var instOpts: inst ? DesktopWidgets.optsFor(inst) : ({})
    readonly property var pickOpt: (instInfo?.options ?? []).find(o => o.kind === "file" || o.kind === "folder") ?? null
    readonly property var colorOpt: (instInfo?.options ?? []).find(o => o.key === "color") ?? null
    readonly property var cfg: !isPhoto && !isInst && widgetName ? Config.options.background.widgets[widgetName] : null
    readonly property string favId: widgetName ? DesktopWidgets.primaryGalleryId(widgetName) : ""

    function openFor(name, px, py) {
        root.widgetName = name;
        root.visible = true;
        Qt.callLater(() => {
            const pw = root.parent?.width ?? 0;
            const ph = root.parent?.height ?? 0;
            root.x = Math.max(4, Math.min(px, pw - menuBackground.width - 4));
            root.y = Math.max(4, Math.min(py, ph - menuBackground.height - 4));
        });
        root.x = px;
        root.y = py;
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
        width: Math.max(230, contentColumn.implicitWidth + 16)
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
            width: menuBackground.width - 16
            spacing: 2

            StyledText {
                Layout.leftMargin: 12
                Layout.topMargin: 4
                Layout.bottomMargin: 2
                text: DesktopWidgets.titleFor(root.widgetName)
                font.pixelSize: 12
                color: Appearance.colors.colSubtext
            }

            DesktopContextMenuItem {
                menuIconName: "tune"
                menuLabel: "Настроить виджет…"
                onItemClicked: {
                    DesktopWidgets.openManager(root.isPhoto ? "photos" : root.isInst ? "inst:" + root.instId : root.widgetName);
                    root.close();
                }
            }

            // ── photo frame ──
            DesktopContextMenuItem {
                visible: root.isPhoto
                menuIconName: "add_photo_alternate"
                menuLabel: (root.photo?.path ?? "") === "" ? "Выбрать фото…" : "Заменить фото…"
                onItemClicked: {
                    DesktopWidgets.photoPickRequested(root.photoId);
                    root.close();
                }
            }
            RowLayout {
                visible: root.isPhoto
                Layout.leftMargin: 12
                Layout.rightMargin: 8
                Layout.topMargin: 4
                Layout.bottomMargin: 4
                spacing: 4
                Repeater {
                    model: [["small", "S"], ["wide", "Ш"], ["tall", "В"], ["large", "L"]]
                    delegate: WidgetMenuChip {
                        required property var modelData
                        label: modelData[1] === "S" ? "Мал." : modelData[1] === "Ш" ? "Шир." : modelData[1] === "В" ? "Верт." : "Бол."
                        active: (root.photo?.size ?? "") === modelData[0]
                        onPicked: DesktopWidgets.updatePhoto(root.photoId, { size: modelData[0] })
                    }
                }
            }
            DesktopContextMenuItem {
                visible: root.isPhoto && (root.photo?.path ?? "") !== ""
                menuIconName: (root.photo?.fit ?? "crop") === "crop" ? "fit_screen" : "crop"
                menuLabel: (root.photo?.fit ?? "crop") === "crop" ? "Вписать целиком" : "Заполнить рамку"
                onItemClicked: {
                    DesktopWidgets.updatePhoto(root.photoId, { fit: (root.photo?.fit ?? "crop") === "crop" ? "fit" : "crop" });
                    root.close();
                }
            }

            // ── macOS-like widget instance ──
            DesktopContextMenuItem {
                visible: root.isInst && root.pickOpt !== null
                menuIconName: root.pickOpt?.kind === "folder" ? "folder_open" : "add_photo_alternate"
                menuLabel: root.pickOpt?.kind === "folder" ? "Выбрать папку…" : "Выбрать фото…"
                onItemClicked: {
                    DesktopWidgets.instancePickRequested(root.instId, root.pickOpt.key, root.pickOpt.kind);
                    root.close();
                }
            }
            RowLayout {
                visible: root.isInst && (root.instInfo?.sizes?.length ?? 0) > 1
                Layout.leftMargin: 12
                Layout.topMargin: 4
                Layout.bottomMargin: 2
                spacing: 4
                Repeater {
                    model: root.instInfo?.sizes ?? []
                    delegate: WidgetMenuChip {
                        required property string modelData
                        label: ({ "small": "Маленький", "medium": "Средний", "large": "Большой" })[modelData] ?? modelData
                        active: root.inst?.size === modelData
                        onPicked: DesktopWidgets.updateInstance(root.instId, { size: modelData })
                    }
                }
            }
            RowLayout {
                visible: root.isInst && !root.instInfo?.noTheme
                Layout.leftMargin: 12
                Layout.topMargin: 2
                Layout.bottomMargin: 4
                spacing: 4
                Repeater {
                    model: [["dark", "Тёмная"], ["light", "Светлая"], ["glass", "Стекло"], ["accent", "Акцент"]]
                    delegate: WidgetMenuChip {
                        required property var modelData
                        label: modelData[1]
                        active: (root.instOpts?.theme ?? "dark") === modelData[0]
                        onPicked: DesktopWidgets.updateInstanceOpts(root.instId, { theme: modelData[0] })
                    }
                }
            }
            RowLayout {
                visible: root.isInst && root.colorOpt !== null
                Layout.leftMargin: 12
                Layout.topMargin: 2
                Layout.bottomMargin: 4
                spacing: 6
                Repeater {
                    model: [["yellow", "#fde68a"], ["pink", "#fbcfe8"], ["green", "#bbf7d0"], ["blue", "#bfdbfe"], ["purple", "#ddd6fe"]]
                    delegate: Rectangle {
                        required property var modelData
                        width: 22; height: 22; radius: 11
                        color: modelData[1]
                        border.width: (root.instOpts?.color ?? "yellow") === modelData[0] ? 2 : 0
                        border.color: Appearance.colors.colOnLayer1
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: DesktopWidgets.updateInstanceOpts(root.instId, { color: parent.modelData[0] })
                        }
                    }
                }
            }

            // ── weather card size ──
            RowLayout {
                visible: root.widgetName === "weatherCard"
                Layout.leftMargin: 12
                Layout.topMargin: 4
                Layout.bottomMargin: 4
                spacing: 4
                WidgetMenuChip {
                    label: "Маленькая"
                    active: root.cfg?.size === "small"
                    onPicked: DesktopWidgets.setConfigSize("weatherCard", "small", 170, 170)
                }
                WidgetMenuChip {
                    label: "Широкая"
                    active: root.cfg?.size === "wide"
                    onPicked: DesktopWidgets.setConfigSize("weatherCard", "wide", 360, 170)
                }
            }
            // ── square clock theme ──
            RowLayout {
                visible: root.widgetName === "squareClock"
                Layout.leftMargin: 12
                Layout.topMargin: 4
                Layout.bottomMargin: 4
                spacing: 4
                Repeater {
                    model: [["light", "Светлые"], ["dark", "Тёмные"], ["glass", "Стекло"]]
                    delegate: WidgetMenuChip {
                        required property var modelData
                        label: modelData[1]
                        active: root.cfg?.theme === modelData[0]
                        onPicked: if (root.cfg) root.cfg.theme = modelData[0]
                    }
                }
            }

            // ── workspaces (several at once) ──
            StyledText {
                Layout.leftMargin: 12
                Layout.topMargin: 6
                text: "Рабочие столы"
                font.pixelSize: 11
                color: Appearance.colors.colSubtext
            }
            Flow {
                id: wsFlow
                Layout.fillWidth: true
                Layout.leftMargin: 12
                Layout.rightMargin: 8
                Layout.bottomMargin: 4
                Layout.preferredWidth: 236
                spacing: 4
                readonly property var _dep: [Config.options.background.widgets, DesktopWidgets.photos, DesktopWidgets.instances]
                readonly property bool all: { _dep; return root.widgetName ? DesktopWidgets.showsOnAllWorkspaces(root.widgetName) : true; }
                readonly property var list: { _dep; return root.widgetName ? DesktopWidgets.workspacesOf(root.widgetName) : []; }
                WidgetMenuChip {
                    label: "Все"
                    active: wsFlow.all
                    onPicked: if (!wsFlow.all) DesktopWidgets.setWorkspaces(root.widgetName, true)
                }
                Repeater {
                    model: 10
                    delegate: WidgetMenuChip {
                        required property int index
                        implicitWidth: 26
                        label: String(index + 1)
                        active: !wsFlow.all && wsFlow.list.indexOf(index + 1) !== -1
                        onPicked: DesktopWidgets.toggleWorkspace(root.widgetName, index + 1)
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 1
                Layout.leftMargin: 8; Layout.rightMargin: 8
                color: Appearance.colors.colLayer2
            }

            DesktopContextMenuItem {
                menuIconName: "star"
                menuLabel: DesktopWidgets.isFavorite(root.favId) ? "Убрать из избранного" : "В избранное"
                onItemClicked: {
                    DesktopWidgets.toggleFavorite(root.favId);
                    root.close();
                }
            }
            DesktopContextMenuItem {
                menuIconName: "dashboard_customize"
                menuLabel: "Изменить виджеты"
                onItemClicked: {
                    DesktopWidgets.enterEdit(root.screenName);
                    root.close();
                }
            }
            DesktopContextMenuItem {
                menuIconName: "remove_circle"
                menuLabel: "Убрать с рабочего стола"
                onItemClicked: {
                    DesktopWidgets.remove(root.widgetName);
                    root.close();
                }
            }
            DesktopContextMenuItem {
                visible: root.isPhoto || root.isInst
                menuIconName: "delete"
                menuLabel: root.isInst ? "Удалить виджет" : "Удалить рамку"
                onItemClicked: {
                    if (root.isInst) DesktopWidgets.deleteInstance(root.instId);
                    else DesktopWidgets.deletePhoto(root.photoId);
                    root.close();
                }
            }
        }
    }
}
