import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import qs.modules.common.widgets
import Qt5Compat.GraphicalEffects as GE

MacCard {
    id: root
    padding: 0
    customBg: "#1a1a1e"
    readonly property string folder: String(opts?.folder || "~/Pictures/Wallparers").replace(/^~/, Quickshell.env("HOME"))
    property int index: 0
    property bool useA: true
    FolderListModel {
        id: files
        folder: "file://" + root.folder
        nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.avif", "*.JPG", "*.JPEG", "*.PNG", "*.bmp"]
        showDirs: false
        sortField: FolderListModel.Name
        onCountChanged: if (count > 0 && imgA.source == "") root.show(Math.floor(Math.random() * count))
    }
    function show(i) {
        if (files.count === 0) return;
        index = (i + files.count) % files.count;
        const path = "file://" + files.get(index, "filePath");
        if (useA) imgB.source = path; else imgA.source = path;
        useA = !useA;
    }
    Timer {
        interval: Math.max(3, Number(root.opts?.interval ?? 15)) * 1000
        running: root.visible && files.count > 1
        repeat: true
        onTriggered: root.show(root.index + 1)
    }
    Item {
        id: frame
        anchors.fill: parent
        layer.enabled: true
        layer.effect: GE.OpacityMask { maskSource: Rectangle { width: frame.width; height: frame.height; radius: root.radius } }
        Image {
            id: imgA
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize.width: 720; sourceSize.height: 720
            opacity: root.useA ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 900; easing.type: Easing.InOutQuad } }
        }
        Image {
            id: imgB
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize.width: 720; sourceSize.height: 720
            opacity: root.useA ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 900; easing.type: Easing.InOutQuad } }
        }
        Rectangle {
            anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
            height: 44
            gradient: Gradient {
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.45) }
            }
        }
    }
    Row {
        anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: 12
        spacing: 5
        MaterialSymbol { text: "photo_library"; iconSize: 14; color: "white"; fill: 1 }
        Text { text: root.folder.split("/").filter(x => x).pop() ?? ""; color: "white"; font.family: root.fontMain; font.pixelSize: 11; font.weight: Font.DemiBold }
    }
    Column {
        anchors.centerIn: parent
        visible: files.count === 0
        spacing: 4
        MaterialSymbol { anchors.horizontalCenter: parent.horizontalCenter; text: "hide_image"; iconSize: 32; color: "white"; opacity: 0.7 }
        Text { text: "В папке нет фото"; color: "white"; opacity: 0.7; font.family: root.fontMain; font.pixelSize: 11 }
    }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton; onClicked: root.show(root.index + 1) }
}
