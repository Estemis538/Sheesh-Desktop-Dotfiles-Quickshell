import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.background.widgets.mac
import qs.modules.systemSettings

SPage {
    id: page
    readonly property string current: Config.options.background.wallpaperPath
    property string folder: current.substring(0, current.lastIndexOf("/"))
    property var files: []
    function load() {
        Sh.run(`find ${Sh.q(folder)} -maxdepth 1 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' -o -iname '*.gif' \\) -printf '%T@ %p\\n' | sort -rn | cut -d' ' -f2- | head -60`,
            o => page.files = o.split("\n").filter(l => l));
    }
    onFolderChanged: load()
    Component.onCompleted: load()
    function apply(path) { Sh.detached(["qs", "-c", "ii", "ipc", "call", "wallpapers", "apply", path]); }

    RoundImage {
        Layout.alignment: Qt.AlignHCenter
        Layout.preferredWidth: 420
        Layout.preferredHeight: 236
        radius: 14
        source: page.current
    }
    Text {
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: 6
        text: page.current.split("/").pop()
        color: SysTheme.fgFaint
        font.family: SysTheme.font
        font.pixelSize: 12
    }

    SHeader { text: "Обои в папке " + page.folder.replace(Quickshell.env("HOME"), "~") }
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: grid.implicitHeight + 24
        radius: SysTheme.radius
        color: SysTheme.card
        border.width: 1
        border.color: SysTheme.border
        GridLayout {
            id: grid
            anchors.fill: parent
            anchors.margins: 12
            columns: Math.max(2, Math.floor((width + 10) / 170))
            columnSpacing: 10
            rowSpacing: 10
            Repeater {
                model: page.files
                Item {
                    id: tile
                    required property string modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: width * 9 / 16
                    readonly property bool isCurrent: modelData === page.current
                    RoundImage {
                        anchors.fill: parent
                        anchors.margins: tile.isCurrent ? 3 : 0
                        radius: 8
                        source: tile.modelData
                    }
                    Rectangle {
                        anchors.fill: parent
                        radius: 10
                        color: "transparent"
                        border.width: tile.isCurrent ? 2 : tMa.containsMouse ? 1 : 0
                        border.color: tile.isCurrent ? SysTheme.accent : Qt.rgba(1, 1, 1, 0.4)
                    }
                    MouseArea { id: tMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: page.apply(tile.modelData) }
                }
            }
        }
    }
    RowLayout {
        Layout.topMargin: 8
        spacing: 8
        SButton { text: "Другие обои…"; icon: "photo_library"; onClicked: Sh.detached("qs -c ii ipc call wallpaperSelector toggle") }
        SButton { text: "Случайные"; icon: "shuffle"; onClicked: Sh.detached("qs -c ii ipc call wallpaperSelector random") }
        SButton { text: "Открыть папку"; icon: "folder_open"; onClicked: Sh.detached(["xdg-open", page.folder]) }
    }

    SHeader { text: "Эффекты" }
    SGroup {
        SRow {
            icon: "3d_rotation"
            title: "Параллакс при смене рабочих столов"
            subtitle: "Обои слегка сдвигаются при переключении"
            SToggle { checked: Config.options.background.parallax.enableWorkspace; onToggled: v => Config.options.background.parallax.enableWorkspace = v }
        }
        SRow {
            icon: "fullscreen"
            title: "Скрывать обои под полноэкранными окнами"
            subtitle: "Экономит ресурсы в играх и видео"
            SToggle { checked: Config.options.background.hideWhenFullscreen; onToggled: v => Config.options.background.hideWhenFullscreen = v }
        }
        SRow {
            icon: "auto_awesome"
            title: "Эффект глубины"
            subtitle: "Часы между объектом на фото и фоном"
            SToggle { checked: Config.options.background.depthEffect.enable; onToggled: v => Config.options.background.depthEffect.enable = v }
        }
        SRow {
            icon: "widgets"
            title: "Виджеты рабочего стола"
            subtitle: "Добавить, убрать и переставить виджеты"
            clickable: true
            chevronIcon: "open_in_new"
            onClicked: Sh.detached("qs -c ii ipc call widgets edit")
        }
    }
}
