import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.systemSettings

SPage {
    id: page
    readonly property string sw: Directories.wallpaperSwitchScriptPath
    property bool working: false
    function regen(extra) {
        page.working = true;
        Sh.run(`sleep 0.6; ${sw} ${extra ?? ""} --noswitch >/dev/null 2>&1`, () => page.working = false);
    }

    SGroup {
        SRow {
            icon: "contrast"
            title: "Режим"
            subtitle: "Цветовая схема оболочки и приложений"
            SSegment {
                model: [{ value: false, label: "Светлый" }, { value: true, label: "Тёмный" }]
                value: Appearance.m3colors.darkmode
                onActivated: v => page.regen("--mode " + (v ? "dark" : "light"))
            }
        }
        SRow {
            icon: "blur_on"
            title: "Прозрачность"
            subtitle: "Полупрозрачные панели оболочки"
            SToggle { checked: Config.options.appearance.transparency.enable; onToggled: v => Config.options.appearance.transparency.enable = v }
        }
    }

    SHeader { text: "Акцентный цвет" }
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: accCol.implicitHeight + 32
        radius: SysTheme.radius
        color: SysTheme.card
        border.width: 1
        border.color: SysTheme.border
        ColumnLayout {
            id: accCol
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12
            RowLayout {
                spacing: 10
                Text { Layout.fillWidth: true; text: Config.options.appearance.palette.accentColor === "" ? "Подбирается по обоям" : "Свой цвет: " + Config.options.appearance.palette.accentColor; color: SysTheme.fg; font.family: SysTheme.font; font.pixelSize: 14 }
                MaterialSymbol { visible: page.working; text: "progress_activity"; iconSize: 18; color: SysTheme.fgDim; RotationAnimation on rotation { running: page.working; from: 0; to: 360; duration: 900; loops: Animation.Infinite } }
            }
            Flow {
                Layout.fillWidth: true
                spacing: 10
                Repeater {
                    model: ["", "#5b8def", "#3fa7d6", "#2fb3a0", "#4cc38a", "#9bc53d", "#e8c74a", "#e9a23b", "#e8743b", "#ec5f59", "#e05a9a", "#b06ee0", "#8a7cf0", "#8e8e93"]
                    Rectangle {
                        id: sw
                        required property string modelData
                        readonly property bool cur: Config.options.appearance.palette.accentColor === modelData
                        width: 34; height: 34; radius: 17
                        color: modelData === "" ? "transparent" : modelData
                        border.width: cur ? 3 : modelData === "" ? 1.5 : 0
                        border.color: cur ? SysTheme.fg : SysTheme.fgDim
                        MaterialSymbol { anchors.centerIn: parent; visible: sw.modelData === ""; text: "wallpaper"; iconSize: 17; color: SysTheme.fgDim }
                        MaterialSymbol { anchors.centerIn: parent; visible: sw.cur && sw.modelData !== ""; text: "check"; iconSize: 18; color: "white" }
                        scale: swMa.containsMouse ? 1.08 : 1
                        Behavior on scale { NumberAnimation { duration: 100 } }
                        MouseArea {
                            id: swMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { Config.options.appearance.palette.accentColor = sw.modelData; page.regen(); }
                        }
                    }
                }
            }
        }
    }

    SHeader { text: "Цветовая схема" }
    SGroup {
        SRow {
            icon: "palette"
            title: "Стиль палитры"
            subtitle: "Как из обоев получаются цвета интерфейса"
            SCombo {
                implicitWidth: 220
                model: [
                    { value: "auto", label: "Автоматически" }, { value: "scheme-tonal-spot", label: "Спокойная" },
                    { value: "scheme-neutral", label: "Нейтральная" }, { value: "scheme-content", label: "По содержимому" },
                    { value: "scheme-fidelity", label: "Точная" }, { value: "scheme-expressive", label: "Выразительная" },
                    { value: "scheme-rainbow", label: "Радужная" },
                    { value: "scheme-fruit-salad", label: "Фруктовая" }, { value: "scheme-monochrome", label: "Монохромная" }
                ]
                value: Config.options.appearance.palette.type
                onActivated: v => { Config.options.appearance.palette.type = v; page.regen(); }
            }
        }
        SRow {
            icon: "apps"
            title: "Красить приложения в цвета обоев"
            subtitle: "GTK и оболочка"
            SToggle { checked: Config.options.appearance.wallpaperTheming.enableAppsAndShell; onToggled: v => { Config.options.appearance.wallpaperTheming.enableAppsAndShell = v; page.regen(); } }
        }
        SRow {
            icon: "widgets"
            title: "Красить Qt-приложения"
            SToggle { checked: Config.options.appearance.wallpaperTheming.enableQtApps; onToggled: v => { Config.options.appearance.wallpaperTheming.enableQtApps = v; page.regen(); } }
        }
        SRow {
            icon: "terminal"
            title: "Красить терминал"
            SToggle { checked: Config.options.appearance.wallpaperTheming.enableTerminal; onToggled: v => { Config.options.appearance.wallpaperTheming.enableTerminal = v; page.regen(); } }
        }
    }
}
