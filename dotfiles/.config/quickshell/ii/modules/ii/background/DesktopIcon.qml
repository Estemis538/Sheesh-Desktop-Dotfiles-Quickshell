import QtQuick
import Qt5Compat.GraphicalEffects
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// Pure visual for one desktop icon; input is handled by DesktopIconLayer.
// Every size comes from DesktopShortcuts.metrics, so cells and visuals always match.
Item {
    id: root

    property string itemKind: "command"
    property string iconSpec: ""
    property string itemTarget: ""
    property string label: ""
    property bool selected: false
    property bool hovered: false
    property bool launching: false
    property bool dragActive: false
    property bool renaming: false
    // App folder: its id (to read the contents) and whether a dragged icon hovers over it.
    property string groupId: ""
    property bool dropHover: false
    readonly property bool isGroup: itemKind === "group"
    readonly property var groupItems: {
        DesktopShortcuts.revision;
        return isGroup ? DesktopShortcuts.childrenOf(groupId) : [];
    }
    property real baseX: 0
    property real baseY: 0
    property real dragDX: 0
    property real dragDY: 0

    signal renameFinished(string text, bool accepted)

    readonly property var m: DesktopShortcuts.metrics
    readonly property string primaryUrl: {
        DesktopEntries.applications.values; // re-evaluate once .desktop entries are loaded
        return DesktopShortcuts.iconUrl(iconSpec, itemKind, itemTarget);
    }
    // If the chosen image is missing, fall back to the theme icon of the command.
    property bool primaryFailed: false
    onPrimaryUrlChanged: primaryFailed = false
    readonly property string imageUrl: (primaryUrl !== "" && !primaryFailed) ? primaryUrl
        : (itemKind === "command" ? Quickshell.iconPath(itemTarget.trim().split(/\s+/)[0].replace(/^.*\//, ""), true) : "")
    // A picture chosen by the user (a file path), as opposed to an icon-theme icon.
    readonly property bool customImage: imageUrl === primaryUrl && primaryUrl.startsWith("file://")
    readonly property bool useImage: imageUrl !== "" && img.status !== Image.Error
    // Pop Cat recycle bin: closed mouth normally, open while a file / shortcut hovers over it
    readonly property bool popcat: itemKind === "trash" && iconSpec === "" && DesktopShortcuts.trashStyle === "popcat"

    width: DesktopShortcuts.cellW
    height: DesktopShortcuts.cellH

    x: baseX + (dragActive ? dragDX : 0)
    y: baseY + (dragActive ? dragDY : 0)
    z: dragActive ? 100 : (renaming ? 50 : (selected ? 2 : 1))
    opacity: dragActive ? 0.8 : 1

    Behavior on x { enabled: !root.dragActive; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
    Behavior on y { enabled: !root.dragActive; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
    Behavior on opacity { NumberAnimation { duration: 120 } }

    // Selection / hover highlight, inset so neighbouring cells never touch.
    Rectangle {
        id: highlight
        anchors.fill: parent
        anchors.margins: 3
        radius: Appearance.rounding.small
        color: root.selected ? Qt.rgba(0.55, 0.75, 1, 0.28) : (root.hovered ? Qt.rgba(1, 1, 1, 0.13) : "transparent")
        border.width: 1
        border.color: root.selected ? Qt.rgba(0.65, 0.82, 1, 0.75) : (root.hovered ? Qt.rgba(1, 1, 1, 0.22) : "transparent")
        Behavior on color { ColorAnimation { duration: 90 } }
        Behavior on border.color { ColorAnimation { duration: 90 } }
    }

    Item {
        id: iconBox
        anchors.top: parent.top
        anchors.topMargin: 8
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.m.icon
        height: root.m.icon
        // Recycle bin grows a bit while something hovers over it
        scale: root.launching ? 0.85 : ((root.dropHover && !root.isGroup) ? 1.15 : 1)
        Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }

        Image {
            id: img
            // Sized to the picture's real aspect so the rounded mask hugs its edges.
            readonly property real aspect: (implicitWidth > 0 && implicitHeight > 0) ? implicitWidth / implicitHeight : 1
            anchors.centerIn: parent
            width: aspect >= 1 ? parent.width : parent.width * aspect
            height: aspect >= 1 ? parent.height / aspect : parent.height
            visible: root.useImage && !root.isGroup && !root.popcat
            source: root.imageUrl
            fillMode: Image.Stretch
            // Only hand-picked pictures get soft corners; theme icons keep their own shape.
            layer.enabled: root.customImage && status === Image.Ready
            layer.smooth: true
            layer.effect: OpacityMask {
                maskSource: Rectangle {
                    width: img.width
                    height: img.height
                    radius: Math.min(img.width, img.height) * 0.2
                }
            }
            asynchronous: true
            smooth: true
            mipmap: true
            sourceSize.width: root.m.icon * 2
            sourceSize.height: root.m.icon * 2
            onStatusChanged: if (status === Image.Error && source.toString() === root.primaryUrl) root.primaryFailed = true
        }

        Image {
            anchors.fill: parent
            visible: root.popcat
            opacity: root.dropHover ? 0 : 1
            source: "file://" + DesktopShortcuts.popcatClosed
            fillMode: Image.PreserveAspectFit
            smooth: true
            mipmap: true
            sourceSize.width: root.m.icon * 2
            sourceSize.height: root.m.icon * 2
        }
        Image {
            anchors.fill: parent
            visible: root.popcat
            opacity: root.dropHover ? 1 : 0
            source: "file://" + DesktopShortcuts.popcatOpen
            fillMode: Image.PreserveAspectFit
            smooth: true
            mipmap: true
            sourceSize.width: root.m.icon * 2
            sourceSize.height: root.m.icon * 2
        }

        MaterialSymbol {
            anchors.centerIn: parent
            visible: !root.useImage && !root.isGroup && !root.popcat
            iconSize: root.m.icon
            text: DesktopShortcuts.iconSymbol(root.iconSpec, root.itemKind)
            color: "white"
            style: Text.Raised
            styleColor: Qt.rgba(0, 0, 0, 0.5)
        }

        // App folder tile: rounded glass square with a mini grid of the apps inside
        Rectangle {
            id: groupTile
            visible: root.isGroup
            anchors.fill: parent
            radius: width * 0.24
            color: root.dropHover ? Qt.rgba(1, 1, 1, 0.38) : Qt.rgba(1, 1, 1, 0.2)
            border.width: root.dropHover ? 2 : 1
            border.color: root.dropHover ? Appearance.colors.colPrimary : Qt.rgba(1, 1, 1, 0.28)
            scale: root.dropHover ? 1.12 : 1
            Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 120 } }

            readonly property int perRow: root.groupItems.length > 4 ? 3 : 2
            readonly property real pad: width * 0.12
            readonly property real gap: width * 0.06
            readonly property real mini: (width - 2 * pad - (perRow - 1) * gap) / perRow

            Grid {
                x: groupTile.pad
                y: groupTile.pad
                columns: groupTile.perRow
                spacing: groupTile.gap
                Repeater {
                    model: root.groupItems.slice(0, groupTile.perRow * groupTile.perRow)
                    delegate: Item {
                        id: mini
                        required property var modelData
                        readonly property string url: {
                            DesktopEntries.applications.values;
                            return DesktopShortcuts.iconUrl(modelData.icon, modelData.kind, modelData.target);
                        }
                        width: groupTile.mini
                        height: groupTile.mini
                        Image {
                            id: miniImg
                            anchors.fill: parent
                            visible: mini.url !== "" && status !== Image.Error
                            source: mini.url
                            sourceSize: Qt.size(groupTile.mini * 2, groupTile.mini * 2)
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                            layer.enabled: mini.url.startsWith("file://") && status === Image.Ready
                            layer.effect: OpacityMask {
                                maskSource: Rectangle { width: miniImg.width; height: miniImg.height; radius: width * 0.22 }
                            }
                        }
                        MaterialSymbol {
                            anchors.centerIn: parent
                            visible: !miniImg.visible
                            text: DesktopShortcuts.iconSymbol(mini.modelData.icon, mini.modelData.kind)
                            iconSize: parent.width
                            color: "white"
                        }
                    }
                }
            }

            MaterialSymbol {
                anchors.centerIn: parent
                visible: root.groupItems.length === 0
                text: "add"
                iconSize: parent.width * 0.45
                color: Qt.rgba(1, 1, 1, 0.75)
            }
        }

        // Recycle bin: number of items in the trash (hidden when empty)
        Rectangle {
            visible: root.itemKind === "trash" && DesktopShortcuts.trashCount > 0
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.rightMargin: -width * 0.25
            anchors.topMargin: -height * 0.25
            height: Math.max(16, root.m.icon * 0.34)
            width: Math.max(height, countText.implicitWidth + height * 0.5)
            radius: height / 2
            color: "#e5484d"
            border.width: 1.5
            border.color: Qt.rgba(0, 0, 0, 0.25)
            Text {
                id: countText
                anchors.centerIn: parent
                text: DesktopShortcuts.trashCount > 99 ? "99+" : DesktopShortcuts.trashCount
                color: "white"
                font.family: Appearance.font.family.main
                font.pixelSize: parent.height * 0.62
                font.weight: Font.Bold
            }
        }

        // Shortcut badge in the bottom-left corner, its look depends on the kind:
        // apps/commands get the classic arrow, sites a globe, files a link; folders none.
        Rectangle {
            id: kindBadge
            readonly property var badgeStyle: ({
                "app":     { sym: "north_east", bg: Qt.rgba(1, 1, 1, 0.92), fg: "#2a4b8d", round: false },
                "command": { sym: "north_east", bg: Qt.rgba(1, 1, 1, 0.92), fg: "#2a4b8d", round: false },
                "url":     { sym: "language",   bg: "#1a73e8",              fg: "white",   round: true  },
                "file":    { sym: "link",       bg: "#f29d38",              fg: "white",   round: false }
            })[root.itemKind]
            visible: DesktopShortcuts.showBadges && badgeStyle !== undefined
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            width: Math.max(12, root.m.icon * 0.3)
            height: width
            radius: badgeStyle?.round ? width / 2 : 3
            color: badgeStyle?.bg ?? "transparent"
            border.width: 1
            border.color: Qt.rgba(0, 0, 0, 0.25)
            MaterialSymbol {
                anchors.centerIn: parent
                text: kindBadge.badgeStyle?.sym ?? ""
                iconSize: parent.width * 0.78
                color: kindBadge.badgeStyle?.fg ?? "white"
            }
        }
    }

    Text {
        id: labelText
        visible: !root.renaming
        anchors.top: iconBox.bottom
        anchors.topMargin: 5
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 6
        anchors.rightMargin: 6
        text: root.label
        color: "white"
        font.family: Appearance.font.family.main
        font.pixelSize: root.m.font
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        // Selected icons show the whole name (like Windows), others are clipped to 2 lines.
        maximumLineCount: root.selected ? 5 : 2
        elide: Text.ElideRight
        style: Text.Outline
        styleColor: Qt.rgba(0, 0, 0, 0.65)
        lineHeight: 1.05
    }

    // Inline rename editor (F2 / "Переименовать")
    Rectangle {
        visible: root.renaming
        anchors.top: iconBox.bottom
        anchors.topMargin: 4
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width - 4
        height: renameInput.contentHeight + 8
        radius: 4
        color: Appearance.colors.colLayer1
        border.color: Appearance.colors.colPrimary
        border.width: 1

        TextInput {
            id: renameInput
            anchors.fill: parent
            anchors.margins: 4
            color: Appearance.colors.colOnLayer1
            selectionColor: Appearance.colors.colPrimary
            selectedTextColor: Appearance.colors.colOnPrimary
            font.family: Appearance.font.family.main
            font.pixelSize: root.m.font
            horizontalAlignment: TextInput.AlignHCenter
            wrapMode: TextInput.Wrap
            selectByMouse: true
            Keys.onReturnPressed: event => { root.renameFinished(text, true); event.accepted = true; }
            Keys.onEnterPressed: event => { root.renameFinished(text, true); event.accepted = true; }
            Keys.onEscapePressed: event => { root.renameFinished(text, false); event.accepted = true; }
            onActiveFocusChanged: if (!activeFocus && root.renaming) root.renameFinished(text, true)
        }
    }

    function _beginRename() {
        renameInput.text = root.label;
        renameInput.selectAll();
        renameInput.forceActiveFocus();
    }
    onRenamingChanged: if (renaming) _beginRename()
    // A freshly created item (e.g. a new app folder) may start in rename mode.
    Component.onCompleted: if (renaming) Qt.callLater(_beginRename)
}
