import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.services
import qs.modules.common
import qs.modules.ii.background.widgets

// One macOS-like widget from background.widgets.instances
AbstractBackgroundWidget {
    id: root
    required property string instId
    configEntryName: "w_" + instId
    configEntry: DesktopWidgets.instanceById(instId)

    implicitWidth: face.implicitWidth
    implicitHeight: face.implicitHeight

    InstanceFace {
        id: face
        anchors.fill: parent
        type: root.configEntry?.type ?? ""
        size: root.configEntry?.size ?? "small"
        opts: DesktopWidgets.optsFor(root.configEntry)
        instId: root.instId
    }

    // file / folder pickers for options
    Process {
        id: picker
        property string key: ""
        stdout: StdioCollector {
            onStreamFinished: {
                const path = text.trim();
                if (path.length > 0) DesktopWidgets.updateInstanceOpts(root.instId, { [picker.key]: path });
            }
        }
    }
    Connections {
        target: DesktopWidgets
        function onInstancePickRequested(id, key, kind) {
            if (id !== root.instId || picker.running) return;
            DesktopWidgets.exitEdit();
            picker.key = key;
            const args = ["zenity", "--file-selection", "--filename=" + Quickshell.env("HOME") + "/Pictures/"];
            if (kind === "folder") args.push("--directory", "--title=Выберите папку");
            else args.push("--title=Выберите фото", "--file-filter=Изображения | *.png *.PNG *.jpg *.jpeg *.JPG *.JPEG *.webp *.avif *.bmp", "--file-filter=Все файлы | *");
            picker.command = args;
            picker.running = true;
        }
    }
}
