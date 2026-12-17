import QtQuick
import QtQuick.Dialogs
import QtQuick.Layouts
import Quickshell
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.background.widgets.mac
import qs.modules.systemSettings

SPage {
    id: page
    property string user: Quickshell.env("USER")
    property string fullName: ""
    property var groups: []
    property string shell: ""
    property string pwChanged: ""
    function refresh() {
        Sh.run("getent passwd \"$USER\"", o => {
            const p = o.trim().split(":");
            page.fullName = (p[4] ?? "").split(",")[0];
            page.shell = p[6] ?? "";
        });
        Sh.run("id -nG", o => page.groups = o.trim().split(" "));
        Sh.run("LANG=C chage -l \"$USER\" 2>/dev/null | head -1 | cut -d: -f2", o => page.pwChanged = o.trim());
    }
    Component.onCompleted: refresh()
    readonly property var groupNames: ({ wheel: "Администратор (sudo)", audio: "Звук", video: "Видео", input: "Устройства ввода", storage: "Накопители", lp: "Печать",
        network: "Сеть", docker: "Docker", wireshark: "Wireshark", uucp: "Последовательные порты (Arduino)", rfkill: "Радиомодули", i2c: "I²C", nopasswdlogin: "Вход без пароля", lock: "Блокировки", sys: "Системная", users: "Пользователи", ollama: "Ollama" })

    FileDialog {
        id: avatarDialog
        title: "Выберите фото"
        nameFilters: ["Изображения (*.png *.jpg *.jpeg *.webp)"]
        onAccepted: {
            const path = String(selectedFile).replace("file://", "");
            Sh.run(["bash", "-c", "magick \"$1\" -resize 512x512^ -gravity center -extent 512x512 \"$HOME/.face\" 2>/dev/null || cp \"$1\" \"$HOME/.face\"", "_", decodeURIComponent(path)], () => SysApp.avatarRev++);
        }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 130
        radius: SysTheme.radius
        color: SysTheme.card
        border.width: 1
        border.color: SysTheme.border
        RowLayout {
            anchors.fill: parent
            anchors.margins: 22
            spacing: 22
            Item {
                implicitWidth: 86; implicitHeight: 86
                Rectangle {
                    anchors.fill: parent; radius: 43; color: "#34343a"
                    Text { anchors.centerIn: parent; visible: !av.ready; text: (page.fullName || page.user).charAt(0).toUpperCase(); color: SysTheme.fg; font.family: SysTheme.font; font.pixelSize: 34; font.weight: Font.DemiBold }
                }
                RoundImage { id: av; anchors.fill: parent; radius: 43; source: SysApp.avatarPath }
                Rectangle {
                    anchors.right: parent.right; anchors.bottom: parent.bottom
                    width: 28; height: 28; radius: 14; color: SysTheme.accent
                    MaterialSymbol { anchors.centerIn: parent; text: "photo_camera"; iconSize: 15; color: "white" }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: avatarDialog.open() }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3
                Text { text: page.fullName || page.user; color: SysTheme.fg; font.family: SysTheme.font; font.pixelSize: 22; font.weight: Font.DemiBold }
                Text { text: page.user + (page.groups.includes("wheel") ? " · администратор" : ""); color: SysTheme.fgDim; font.family: SysTheme.font; font.pixelSize: 13 }
            }
        }
    }

    SHeader { text: "Профиль" }
    SGroup {
        SRow {
            icon: "badge"
            title: "Отображаемое имя"
            subtitle: page.fullName || "Не задано"
            SButton { text: "Изменить"; onClicked: SysApp.prompt({ title: "Отображаемое имя", text: "Видно на экране входа и в «Параметрах».", value: page.fullName, okText: "Сохранить" }, v => Sh.terminal("chfn -f " + Sh.q(v.trim()), "Имя пользователя")) }
        }
        SRow {
            icon: "account_circle"
            title: "Фото профиля"
            subtitle: "Хранится в ~/.face"
            SButton { text: "Выбрать фото"; onClicked: avatarDialog.open() }
        }
    }

    SHeader { text: "Безопасность" }
    SGroup {
        SRow {
            icon: "password"
            title: "Пароль"
            subtitle: page.pwChanged ? "Последнее изменение: " + page.pwChanged : ""
            SButton { text: "Сменить пароль"; onClicked: Sh.terminal("passwd", "Смена пароля") }
        }
        SRow {
            icon: "lock"
            title: "Экран блокировки"
            clickable: true
            onClicked: SysApp.open("personalization/lock")
        }
    }

    SHeader { text: "Дополнительно" }
    SGroup {
        SRow {
            icon: "terminal"
            title: "Командная оболочка"
            subtitle: page.shell
            SCombo {
                id: shellCombo
                property var shells: []
                Component.onCompleted: Sh.run("grep -v '^#' /etc/shells | grep -E 'bash|zsh|fish|nu' | sort -u", o => shellCombo.shells = o.trim().split("\n"))
                implicitWidth: 200
                model: shells
                value: page.shell
                onActivated: v => Sh.terminal("chsh -s " + Sh.q(v), "Смена оболочки")
            }
        }
        SRow {
            icon: "group"
            title: "Группы"
            subtitle: page.groups.map(g => page.groupNames[g] ?? g).join(", ")
        }
    }
}
