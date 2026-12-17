import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.services
import qs.modules.common
import qs.modules.ii.background.widgets

// One photo frame from background.widgets.photos
AbstractBackgroundWidget {
    id: root
    required property string photoId
    configEntryName: "photo_" + photoId
    configEntry: DesktopWidgets.photoById(photoId)

    implicitWidth: face.implicitWidth
    implicitHeight: face.implicitHeight

    function pickPhoto() {
        if (picker.running) return;
        DesktopWidgets.exitEdit();
        const cur = root.configEntry?.path ?? "";
        const dir = cur !== "" ? cur.substring(0, cur.lastIndexOf("/") + 1) : Quickshell.env("HOME") + "/Pictures/";
        picker.command = ["zenity", "--file-selection", "--title=Выберите фото",
            "--filename=" + dir,
            "--file-filter=Изображения | *.png *.PNG *.jpg *.jpeg *.JPG *.JPEG *.webp *.avif *.gif *.bmp",
            "--file-filter=Все файлы | *"];
        picker.running = true;
    }

    Process {
        id: picker
        stdout: StdioCollector {
            onStreamFinished: {
                const path = text.trim();
                if (path.length > 0) DesktopWidgets.updatePhoto(root.photoId, { path: path });
            }
        }
    }

    Connections {
        target: DesktopWidgets
        function onPhotoPickRequested(id) { if (id === root.photoId) root.pickPhoto(); }
    }

    onClicked: (mouse) => {
        if (mouse.button === Qt.LeftButton && (root.configEntry?.path ?? "") === "") root.pickPhoto();
    }

    PhotoFace {
        id: face
        anchors.fill: parent
        path: root.configEntry?.path ?? ""
        size: root.configEntry?.size ?? "small"
        radius: root.configEntry?.radius ?? 24
        fit: root.configEntry?.fit ?? "crop"
    }
}
