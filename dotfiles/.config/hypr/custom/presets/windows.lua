-- Sheesh Desktop: Windows-like keybinds.
-- Loaded after the Sheesh binds (hyprland/keybinds.lua, custom/general.lua, custom/keybinds.lua):
-- every shortcut that Windows has is re-bound to do the same thing here, everything else keeps
-- the Sheesh bind. Selected by the installer (custom/keybinds_preset.lua).

local qs = "qs -c $qsConfig ipc call"
local settings = "$HOME/.config/quickshell/open-system-settings.sh"

-- Any key held with Win cancels the "Win alone" action (same as hyprland/keybinds.lua)
local function interrupt()
    _G.hyprtaskingSuperAlone = false
    hl.dispatch(hl.dsp.global("quickshell:searchToggleReleaseInterrupt"))
end

-- hl.unbind drops every bind of a combo, also the interrupt one: put it back
local function rebind(key, action, opts)
    hl.unbind(key)
    if key:find("SUPER") then
        hl.bind(key, interrupt, { transparent = true, non_consuming = true, ignore_mods = true })
    end
    hl.bind(key, action, opts or {})
end

-- ── Windows helpers ─────────────────────────────────────────────────────
local function move_win(addr, ws, follow)
    hl.dispatch(hl.dsp.window.move({ workspace = ws, follow = follow or false, window = "address:" .. addr }))
end

-- Win+D: hide every window of this workspace, again: bring them back
_G.sheeshDesktopShown = nil
local function toggle_desktop()
    local ws = hl.get_active_workspace()
    if not ws then return end
    if _G.sheeshDesktopShown and _G.sheeshDesktopShown.ws == ws.id then
        for _, addr in ipairs(_G.sheeshDesktopShown.windows) do move_win(addr, ws.id) end
        _G.sheeshDesktopShown = nil
        return
    end
    local list = {}
    for _, w in ipairs(hl.get_workspace_windows(ws.id) or {}) do
        table.insert(list, w.address)
        move_win(w.address, "special:minimized")
    end
    _G.sheeshDesktopShown = { ws = ws.id, windows = list }
end

-- Win+M: minimize all, Win+Shift+M: restore them
local function minimize_all()
    local ws = hl.get_active_workspace()
    if not ws then return end
    local list = {}
    for _, w in ipairs(hl.get_workspace_windows(ws.id) or {}) do
        table.insert(list, w.address)
        move_win(w.address, "special:minimized")
    end
    _G.sheeshDesktopShown = { ws = ws.id, windows = list }
end
local function restore_all()
    local s = _G.sheeshDesktopShown
    if not s then return end
    for _, addr in ipairs(s.windows) do move_win(addr, s.ws) end
    _G.sheeshDesktopShown = nil
end

-- Win+Down: un-maximize, or minimize when it is not maximized
local function win_down()
    local w = hl.get_active_window()
    if not w then return end
    if w.fullscreen and w.fullscreen > 0 then
        hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "unset" }))
    else
        move_win(w.address, "special:minimized")
    end
end

-- ── Start menu: Win alone opens search (instead of the workspace overview) ─
_G.sheeshWinAlone = function()
    hl.dispatch(hl.dsp.global("quickshell:searchToggle"))
end

-- ── Windows shortcuts ───────────────────────────────────────────────────
rebind("SUPER + S", hl.dsp.global("quickshell:searchToggle"), { description = "Search" })
rebind("SUPER + Q", hl.dsp.global("quickshell:searchToggle"))
rebind("SUPER + R", hl.dsp.global("quickshell:searchToggle"), { description = "Run" })
rebind("SUPER + I", hl.dsp.exec_cmd(settings), { description = "Settings" })
rebind("SUPER + A", hl.dsp.global("quickshell:sidebarRightToggle"), { description = "Quick settings" })
rebind("SUPER + N", hl.dsp.global("quickshell:sidebarRightToggle"), { description = "Notification center" })
rebind("SUPER + W", hl.dsp.global("quickshell:sidebarLeftToggle"), { description = "Widgets" })
rebind("SUPER + C", hl.dsp.global("quickshell:sidebarLeftToggle"), { description = "AI chat (Copilot)" })
rebind("SUPER + V", hl.dsp.global("quickshell:overviewClipboardToggle"), { description = "Clipboard history" })
rebind("SUPER + Period", hl.dsp.global("quickshell:overviewEmojiToggle"), { description = "Emoji" })
rebind("SUPER + Semicolon", hl.dsp.global("quickshell:overviewEmojiToggle"))
rebind("SUPER + X", hl.dsp.global("quickshell:sessionToggle"), { description = "Power menu" })
rebind("SUPER + U", hl.dsp.exec_cmd(settings .. " accessibility"), { description = "Accessibility" })
rebind("SUPER + Pause", hl.dsp.exec_cmd(settings .. " system/about"), { description = "About this PC" })
rebind("CTRL + SUPER + O", hl.dsp.global("quickshell:oskToggle"), { description = "On-screen keyboard" })
rebind("SUPER + ALT + K", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_SOURCE@ toggle"), { description = "Mute microphone" })
rebind("SUPER + Space", hl.dsp.exec_cmd("hyprctl switchxkblayout all next"), { description = "Switch keyboard layout" })

-- Windows and desktops
rebind("SUPER + D", toggle_desktop, { description = "Show desktop" })
rebind("SUPER + M", minimize_all, { description = "Minimize all" })
rebind("SUPER + SHIFT + M", restore_all, { description = "Restore minimized" })
rebind("SUPER + Up", hl.dsp.window.fullscreen({ mode = "maximized", action = "set" }), { description = "Maximize" })
rebind("SUPER + Down", win_down, { description = "Restore / minimize" })
rebind("SUPER + Left", hl.dsp.window.move({ direction = "l" }), { description = "Snap left" })
rebind("SUPER + Right", hl.dsp.window.move({ direction = "r" }), { description = "Snap right" })
rebind("SUPER + SHIFT + Left", hl.dsp.window.move({ monitor = "l" }), { description = "Move to left monitor" })
rebind("SUPER + SHIFT + Right", hl.dsp.window.move({ monitor = "r" }), { description = "Move to right monitor" })
rebind("CTRL + SUPER + D", hl.dsp.focus({ workspace = "empty" }), { description = "New desktop" })
rebind("ALT + Tab", function()
    hl.dispatch(hl.dsp.window.cycle_next())
    hl.dispatch(hl.dsp.window.bring_to_top())
end, { description = "Switch windows" })
rebind("ALT + SHIFT + Tab", function()
    hl.dispatch(hl.dsp.window.cycle_next({ next = false }))
    hl.dispatch(hl.dsp.window.bring_to_top())
end)

-- Screenshots: PrtScn = snip (Windows 11), Win+PrtScn = whole screen into Pictures/Screenshots
rebind("Print", hl.dsp.global("quickshell:regionScreenshot"), { description = "Snipping tool" })
rebind("SUPER + Print", hl.dsp.exec_cmd(
    "mkdir -p ~/Pictures/Screenshots && grim -o \"$(hyprctl activeworkspace -j | jq -r '.monitor')\" ~/Pictures/Screenshots/$(date +%Y%m%d_%H%M%S).png"),
    { description = "Screenshot to Pictures" })

-- ── Sheesh binds that Windows took: moved to free keys ──────────────────
local mediaNext = "playerctl next || playerctl position `bc <<< \"100 * $(playerctl metadata mpris:length) / 1000000 / 100\"`"
rebind("SUPER + ALT + Right", hl.dsp.exec_cmd(mediaNext), { description = "Media: Next track" })
rebind("SUPER + ALT + Left", hl.dsp.exec_cmd("playerctl previous"), { description = "Media: Previous track" })
rebind("SUPER + ALT + Down", hl.dsp.exec_cmd("playerctl play-pause"), { description = "Media: Play/pause" })
rebind("SUPER + SHIFT + W", hl.dsp.exec_cmd(browser or "firefox"), { description = "App: Browser" })
rebind("SUPER + ALT + Space", function()
    if hl.plugin.hyprtasking then hl.plugin.hyprtasking.toggle("all") end
end, { description = "Overview of all desktops" })
