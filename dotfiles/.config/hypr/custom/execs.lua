
require("custom.autostart") -- apps from «Параметры» → Автозагрузка

-- Sheesh Desktop: build the Hyprland plugins on the first login after ./install.sh
hl.on("hyprland.start", function ()
    hl.exec_cmd("[ -f ~/.local/state/sheesh/plugins-pending ] && kitty -1 --title 'Sheesh: plugins' ~/.config/hypr/custom/scripts/sheesh-plugins.sh")
    -- theme colours from the wallpaper, once
    hl.exec_cmd("[ -f ~/.local/state/sheesh/colors-pending ] && sleep 3 && ~/.config/quickshell/ii/scripts/colors/switchwall.sh --noswitch && rm -f ~/.local/state/sheesh/colors-pending")
end)
