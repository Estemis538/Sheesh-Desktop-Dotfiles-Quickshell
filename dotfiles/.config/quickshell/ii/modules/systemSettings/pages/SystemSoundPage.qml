import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.systemSettings

SPage {
    id: page
    PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource].concat(Audio.outputAppNodes).concat(Audio.inputAppNodes) }

    SHeader { text: "Вывод"; Layout.topMargin: 0 }
    SGroup {
        SRow {
            icon: "speaker"
            title: "Устройство вывода"
            subtitle: "Куда идёт звук"
            SCombo {
                implicitWidth: 300
                model: Audio.outputDevices.map(n => ({ value: n.id, label: Audio.friendlyDeviceName(n) }))
                value: Pipewire.defaultAudioSink?.id
                onActivated: v => Audio.setDefaultSink(Audio.outputDevices.find(n => n.id === v))
            }
        }
        SRow {
            icon: Pipewire.defaultAudioSink?.audio.muted ? "volume_off" : "volume_up"
            title: "Громкость"
            SToggle {
                showLabel: false
                checked: !(Pipewire.defaultAudioSink?.audio.muted ?? false)
                onToggled: v => { if (Pipewire.defaultAudioSink) Pipewire.defaultAudioSink.audio.muted = !v; }
            }
            SSlider {
                from: 0; to: 100
                value: Math.round((Pipewire.defaultAudioSink?.audio.volume ?? 0) * 100)
                suffix: "%"
                onMoved: v => { if (Pipewire.defaultAudioSink) Pipewire.defaultAudioSink.audio.volume = v / 100; }
            }
        }
        SRow {
            icon: "shield"
            title: "Защита слуха"
            subtitle: "Не давать громкости резко подскочить"
            SToggle { checked: Config.options.audio.protection.enable; onToggled: v => Config.options.audio.protection.enable = v }
        }
    }

    SHeader { text: "Ввод" }
    SGroup {
        SRow {
            icon: "mic"
            title: "Микрофон"
            subtitle: "Устройство для записи и звонков"
            SCombo {
                implicitWidth: 300
                model: Audio.inputDevices.map(n => ({ value: n.id, label: Audio.friendlyDeviceName(n) }))
                value: Pipewire.defaultAudioSource?.id
                onActivated: v => Audio.setDefaultSource(Audio.inputDevices.find(n => n.id === v))
            }
        }
        SRow {
            icon: Pipewire.defaultAudioSource?.audio.muted ? "mic_off" : "mic"
            title: "Громкость микрофона"
            SToggle {
                checked: !(Pipewire.defaultAudioSource?.audio.muted ?? false)
                onToggled: v => { if (Pipewire.defaultAudioSource) Pipewire.defaultAudioSource.audio.muted = !v; }
            }
            SSlider {
                from: 0; to: 100
                value: Math.round((Pipewire.defaultAudioSource?.audio.volume ?? 0) * 100)
                suffix: "%"
                onMoved: v => { if (Pipewire.defaultAudioSource) Pipewire.defaultAudioSource.audio.volume = v / 100; }
            }
        }
    }

    SHeader { text: "Громкость приложений"; visible: Audio.outputAppNodes.length > 0 }
    SGroup {
        visible: Audio.outputAppNodes.length > 0
        Repeater {
            model: Audio.outputAppNodes
            SRow {
                required property var modelData
                icon: "graphic_eq"
                title: Audio.appNodeDisplayName(modelData)
                SSlider {
                    from: 0; to: 100
                    value: Math.round((modelData.audio?.volume ?? 0) * 100)
                    suffix: "%"
                    onMoved: v => modelData.audio.volume = v / 100
                }
            }
        }
    }

    SHeader { text: "Системные звуки" }
    SGroup {
        SRow {
            icon: "battery_alert"
            title: "Звук низкого заряда"
            SToggle { checked: Config.options.sounds.battery; onToggled: v => Config.options.sounds.battery = v }
        }
        SRow {
            icon: "timer"
            title: "Звук таймера помодоро"
            SToggle { checked: Config.options.sounds.pomodoro; onToggled: v => Config.options.sounds.pomodoro = v }
        }
        SRow {
            icon: "tune"
            title: "Расширенный микшер"
            subtitle: "pavucontrol: все потоки, профили карт, задержки"
            clickable: true
            chevronIcon: "open_in_new"
            onClicked: Sh.detached("pavucontrol-qt || pavucontrol || pwvucontrol")
        }
    }
}
