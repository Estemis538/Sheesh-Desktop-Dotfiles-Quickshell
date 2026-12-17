import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.systemSettings

SPage {
    id: page
    readonly property string layout: Config.options.taskbar.enable ? "taskbar" : Config.options.bar.vertical ? "vertical" : "bar"

    SGroup {
        SRow {
            icon: "space_dashboard"
            title: "Главная панель"
            subtitle: page.layout === "taskbar" ? "Панель задач с приложениями внизу экрана" : page.layout === "vertical" ? "Узкая панель сбоку экрана" : "Панель с часами и индикаторами по краю экрана"
            SSegment {
                model: [{ value: "bar", label: "Панель" }, { value: "vertical", label: "Боковая" }, { value: "taskbar", label: "Панель задач" }]
                value: page.layout
                onActivated: v => {
                    Config.options.taskbar.enable = v === "taskbar";
                    Config.options.bar.vertical = v === "vertical";
                }
            }
        }
    }

    SHeader { text: "Панель"; visible: page.layout !== "taskbar" }
    SGroup {
        visible: page.layout !== "taskbar"
        SRow {
            icon: "vertical_align_bottom"
            title: page.layout === "vertical" ? "Справа" : "Внизу экрана"
            SToggle { checked: Config.options.bar.bottom; onToggled: v => Config.options.bar.bottom = v }
        }
        SRow {
            icon: "visibility_off"
            title: "Автоматически скрывать"
            subtitle: "Панель появляется при наведении на край или по Super"
            SToggle { checked: Config.options.bar.autoHide.enable; onToggled: v => Config.options.bar.autoHide.enable = v }
        }
        SRow {
            icon: "rounded_corner"
            title: "Стиль углов"
            SSegment {
                model: [{ value: 0, label: "Прилегающая" }, { value: 1, label: "Плавающая" }, { value: 2, label: "Прямая" }]
                value: Config.options.bar.cornerStyle
                onActivated: v => Config.options.bar.cornerStyle = v
            }
        }
        SRow {
            icon: "apps"
            title: "Значки приложений на рабочих столах"
            SToggle { checked: Config.options.bar.workspaces.showAppIcons; onToggled: v => Config.options.bar.workspaces.showAppIcons = v }
        }
        SRow {
            icon: "partly_cloudy_day"
            title: "Погода"
            SToggle { checked: Config.options.bar.weather.enable; onToggled: v => Config.options.bar.weather.enable = v }
        }
    }

    SHeader { text: "Кнопки на панели"; visible: page.layout !== "taskbar" }
    SGroup {
        visible: page.layout !== "taskbar"
        SRow { icon: "screenshot_region"; title: "Снимок области"; SToggle { checked: Config.options.bar.utilButtons.showScreenSnip; onToggled: v => Config.options.bar.utilButtons.showScreenSnip = v } }
        SRow { icon: "videocam"; title: "Запись экрана"; SToggle { checked: Config.options.bar.utilButtons.showScreenRecord; onToggled: v => Config.options.bar.utilButtons.showScreenRecord = v } }
        SRow { icon: "colorize"; title: "Пипетка"; SToggle { checked: Config.options.bar.utilButtons.showColorPicker; onToggled: v => Config.options.bar.utilButtons.showColorPicker = v } }
        SRow { icon: "mic"; title: "Микрофон"; SToggle { checked: Config.options.bar.utilButtons.showMicToggle; onToggled: v => Config.options.bar.utilButtons.showMicToggle = v } }
        SRow { icon: "keyboard"; title: "Экранная клавиатура"; SToggle { checked: Config.options.bar.utilButtons.showKeyboardToggle; onToggled: v => Config.options.bar.utilButtons.showKeyboardToggle = v } }
        SRow { icon: "dark_mode"; title: "Тёмная тема"; SToggle { checked: Config.options.bar.utilButtons.showDarkModeToggle; onToggled: v => Config.options.bar.utilButtons.showDarkModeToggle = v } }
        SRow { icon: "speed"; title: "Режим питания"; SToggle { checked: Config.options.bar.utilButtons.showPerformanceProfileToggle; onToggled: v => Config.options.bar.utilButtons.showPerformanceProfileToggle = v } }
    }

    SHeader { text: "Панель задач"; visible: page.layout === "taskbar" }
    SGroup {
        visible: page.layout === "taskbar"
        SRow {
            icon: "height"
            title: "Высота"
            SSlider { from: 36; to: 72; suffix: " px"; value: Config.options.taskbar.height; onReleased: v => Config.options.taskbar.height = Math.round(v) }
        }
        SRow {
            icon: "format_align_center"
            title: "Приложения по центру"
            SToggle { checked: Config.options.taskbar.centerApps; onToggled: v => Config.options.taskbar.centerApps = v }
        }
        SRow {
            icon: "rounded_corner"
            title: "Скругление"
            SSlider { from: 0; to: 30; suffix: " px"; value: Config.options.taskbar.rounding; onReleased: v => Config.options.taskbar.rounding = Math.round(v) }
        }
        SRow {
            icon: "opacity"
            title: "Непрозрачность фона"
            SSlider { from: 0; to: 1; stepSize: 0.01; displayFactor: 100; suffix: "%"; value: Config.options.taskbar.look.panelOpacity; onReleased: v => Config.options.taskbar.look.panelOpacity = v }
        }
    }

    SHeader { text: "Док"; visible: page.layout !== "taskbar" }
    SGroup {
        visible: page.layout !== "taskbar"
        SRow {
            icon: "dock_to_bottom"
            title: "Док с приложениями"
            SToggle { checked: Config.options.dock.enable; onToggled: v => Config.options.dock.enable = v }
        }
        SRow {
            visible: Config.options.dock.enable
            icon: "pan_tool_alt"
            title: "Показывать при наведении"
            subtitle: "Иначе только на пустом рабочем столе"
            SToggle { checked: Config.options.dock.hoverToReveal; onToggled: v => Config.options.dock.hoverToReveal = v }
        }
        SRow {
            visible: Config.options.dock.enable
            icon: "height"
            title: "Размер"
            SSlider { from: 40; to: 90; suffix: " px"; value: Config.options.dock.height; onReleased: v => Config.options.dock.height = Math.round(v) }
        }
    }

    SHeader { text: "Рабочий стол" }
    SGroup {
        SRow {
            icon: "visibility_off"
            title: "Скрыть всё с рабочего стола"
            subtitle: "Виджеты и ярлыки"
            SToggle { checked: Config.options.background.hideDesktop; onToggled: v => Config.options.background.hideDesktop = v }
        }
        SRow {
            icon: "rounded_corner"
            title: "Скруглённые углы экрана"
            SSegment {
                model: [{ value: 0, label: "Нет" }, { value: 2, label: "Не в полноэкранном" }, { value: 1, label: "Всегда" }]
                value: Config.options.appearance.fakeScreenRounding
                onActivated: v => Config.options.appearance.fakeScreenRounding = v
            }
        }
    }

    SHeader { text: "Остальное" }
    SGroup {
        SRow {
            icon: "tune"
            title: "Все настройки оболочки"
            subtitle: "Подробные параметры панелей, боковых панелей, виджетов"
            clickable: true
            chevronIcon: "open_in_new"
            onClicked: Sh.detached("qs -p ~/.config/quickshell/ii/settings.qml")
        }
    }
}
