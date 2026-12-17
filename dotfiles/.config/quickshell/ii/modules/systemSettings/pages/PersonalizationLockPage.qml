import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.systemSettings

SPage {
    SGroup {
        SRow {
            icon: "blur_on"
            title: "Размытые обои"
            SToggle { checked: Config.options.lock.blur.enable; onToggled: v => Config.options.lock.blur.enable = v }
        }
        SRow {
            visible: Config.options.lock.blur.enable
            icon: "lens_blur"
            title: "Сила размытия"
            SSlider { from: 10; to: 200; value: Config.options.lock.blur.radius; onReleased: v => Config.options.lock.blur.radius = Math.round(v) }
        }
        SRow {
            icon: "schedule"
            title: "Часы по центру"
            SToggle { checked: Config.options.lock.centerClock; onToggled: v => Config.options.lock.centerClock = v }
        }
        SRow {
            icon: "lock"
            title: "Надпись «Заблокировано»"
            SToggle { checked: Config.options.lock.showLockedText; onToggled: v => Config.options.lock.showLockedText = v }
        }
        SRow {
            icon: "auto_awesome"
            title: "Часы с эффектом глубины на экране блокировки"
            visible: Config.options.background.depthEffect.enable
            SToggle { checked: Config.options.background.depthEffect.showWhenLocked; onToggled: v => Config.options.background.depthEffect.showWhenLocked = v }
        }
    }
    SHeader { text: "Безопасность" }
    SGroup {
        SRow {
            icon: "key"
            title: "Разблокировать связку ключей"
            subtitle: "Пароли браузеров и приложений станут доступны после входа"
            SToggle { checked: Config.options.lock.security.unlockKeyring; onToggled: v => Config.options.lock.security.unlockKeyring = v }
        }
        SRow {
            icon: "power_settings_new"
            title: "Пароль для выключения с экрана блокировки"
            SToggle { checked: Config.options.lock.security.requirePasswordToPower; onToggled: v => Config.options.lock.security.requirePasswordToPower = v }
        }
        SRow {
            icon: "login"
            title: "Блокировать при запуске"
            subtitle: "Экран блокировки сразу после входа в систему"
            SToggle { checked: Config.options.lock.launchOnStartup; onToggled: v => Config.options.lock.launchOnStartup = v }
        }
    }
    RowLayout {
        Layout.topMargin: 10
        SButton { text: "Заблокировать сейчас"; icon: "lock"; onClicked: Sh.detached("qs -c ii ipc call lock activate") }
        SButton { text: "Время до блокировки"; icon: "timer"; onClicked: SysApp.open("system/power") }
    }
}
