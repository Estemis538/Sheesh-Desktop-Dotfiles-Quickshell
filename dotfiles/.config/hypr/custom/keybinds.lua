-- Edit Keybinds
hl.bind("CTRL+SUPER+ALT+Slash", hl.dsp.exec_cmd("pw-play /usr/share/sounds/freedesktop/stereo/window-attention.oga & notify-send 'Hyprland' 'Открыт конфиг клавиш' -i text-editor && xdg-open ~/.config/hypr/custom/keybinds.lua"), {description = "Edit user keybinds"} )

--Mission Center SUPER+Q--
hl.bind("SUPER + Q", hl.dsp.exec_cmd("pw-play /usr/share/sounds/freedesktop/stereo/window-attention.oga & notify-send 'Mission Center' 'Открыт диспетчер задач' -i utilities-system-monitor && missioncenter"), {description = "Open Mission Center"})

--GnomeCalculator--
hl.bind("SUPER + Y", hl.dsp.exec_cmd("pw-play /usr/share/sounds/freedesktop/stereo/window-attention.oga & notify-send 'Калькулятор' 'Открыт калькулятор' -i accessories-calculator && gnome-calculator"), {description = "Open Calculator"})


--##! EskaApps
--Spotify--
hl.bind("SUPER + U", hl.dsp.exec_cmd("pw-play /usr/share/sounds/freedesktop/stereo/window-attention.oga & notify-send 'Spotify' 'Открыт Spotify' -i spotify && spotify"),
    { description = "Open Spotify" })

--Screenshot--
-- hl.bind("Print", hl.dsp.exec_cmd([[  --
-- bash -c ' --
-- mkdir -p ~/Pictures/Screenshots --
-- FILE=~/Pictures/Screenshots/$(date +%Y%m%d_%H%M%S).png --
-- grim -g "$(slurp)" "$FILE" && wl-copy < "$FILE" && pw-play /usr/share/sounds/freedesktop/stereo/window-attention.oga & notify-send "Скриншот" "Сохранен и скопирован в буфер" -i camera-photo --
-- ' --
-- ]]), { --
--    locked = true, --
--    description = "Screenshot: Save region to file and copy to clipboard" --
-- }) --


hl.bind("Print", hl.dsp.exec_cmd([[
bash -c '
mkdir -p ~/Pictures/Screenshots
FILE=~/Pictures/Screenshots/$(date +%Y%m%d_%H%M%S).png
grim -g "$(slurp)" "$FILE" && wl-copy < "$FILE" && pw-play /usr/share/sounds/freedesktop/stereo/window-attention.oga
'
]]), {
    locked = true,
    description = "Screenshot: Save region to file and copy to clipboard"
})



--Rog Control Center--
hl.bind("XF86Launch3 ",hl.dsp.exec_cmd("pw-play /usr/share/sounds/freedesktop/stereo/window-attention.oga & notify-send 'ROG Control Center' 'Открыт ROG Control Center' -i rog-control-center && rog-control-center"),
    { description = "Open rog-control-center"})

--Code--
hl.bind("SUPER + I", hl.dsp.exec_cmd("pw-play /usr/share/sounds/freedesktop/stereo/window-attention.oga & notify-send 'VS Code' 'Открыт VS Code' -i vscode && code"), 
    { description = "Open VS Code" })

--Hyprsunset Toggle--
hl.bind("SUPER + H", hl.dsp.exec_cmd("pw-play /usr/share/sounds/freedesktop/stereo/window-attention.oga & notify-send 'Экран' 'Переключен режим защиты глаз' -i display && bash $HOME/.config/hypr/Scripts/hyprsunset-toggle.sh"),
    { description = "Toggle Light/Night Mode" })

--Rofi--
--hl.bind("SUPER + J",hl.dsp.exec_cmd("pw-play /usr/share/sounds/freedesktop/stereo/window-attention.oga & notify-send 'Rofi' 'Открыто меню приложений' -i application-x-executable && rofi -show drun -theme ~/.local/share/rofi/themes/launchpad.rasi -show-icons"),--
    --{ description = "Open Rofi App Launcher" })--

--hyprspace plugin--
local config = {
    -- ... другие ваши настройки (input, general, etc.) ...
    plugin = {
        overview = {
            panelColor = "rgba(0, 0, 0, 0.5)",
            switchOnDrop = true,
            exitOnSwitch = true,
            showNewWorkspace = true,
            -- overrideAnims = true,
        }
    }
}

--Asusctl (закомментировано, но тоже обновлено на будущее)--
--hl.bind("F4 + Fn",hl.dsp.exec_cmd("pw-play /usr/share/sounds/freedesktop/stereo/window-attention.oga & notify-send 'Aura' 'Следующий режим подсветки' -i keyboard && asusctl aura effect --next-mode"), 
--    { description = "Next Aura Effect"})--


hl.bind("F11", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }),
    { description = "Window: Fullscreen" })



hl.bind("SUPER + W", hl.dsp.exec_cmd(
    "pw-play /usr/share/sounds/freedesktop/stereo/window-attention.oga & " ..
    "notify-send -a 'Firefox' -i firefox 'Браузер' 'Запуск Firefox'; " ..
    "firefox"
), {description = "Open Zen Browser"})

-- Search (same as the taskbar search button)
hl.bind("SUPER + P", hl.dsp.global("quickshell:searchToggle"), { description = "Shell: Toggle search" })

-- Sheesh Desktop: keybind preset chosen in the installer (custom/keybinds_preset.lua)
if is_file_exists(HOME .. "/.config/hypr/custom/keybinds_preset.lua") then
    require("custom.keybinds_preset")
end
