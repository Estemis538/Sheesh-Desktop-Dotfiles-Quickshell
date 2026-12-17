-- hyprbars: только если плагин загружен (иначе ошибка и весь файл не применяется)
if hl.plugin.hyprbars then
hl.config({
    ["plugin.hyprbars.bar_height"] = 26,
    ["plugin.hyprbars.bar_text_size"] = 13,
    ["plugin.hyprbars.buttons_on_hover"] = false,
    ["plugin.hyprbars.bar_color"] = "rgba(00000078)",
    ["plugin.hyprbars.on_double_click"] = "hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = \"maximized\", action = \"toggle\" })'",
})

-- ==========================================
-- КНОПКА СЛЕВА (Закрепление окна)
-- ==========================================
hl.config({ ["plugin.hyprbars.bar_buttons_alignment"] = "left" })
hl.plugin.hyprbars.add_button({
    bg_color = "rgb(226, 226, 226)", -- Приятный синий цвет
    fg_color = "rgb(0, 0, 0)",
    size     = 12,
    icon     = "",
    action   = "hyprctl dispatch 'hl.dsp.window.pin()'"
})

-- ==========================================
-- КНОПКИ СПРАВА (Управление окном)
-- ==========================================
hl.config({ ["plugin.hyprbars.bar_buttons_alignment"] = "right" })

-- Развернуть (Максимизировать)
hl.plugin.hyprbars.add_button({
    bg_color = "rgb(26, 188, 156)",
    fg_color = "rgb(0, 0, 0)",
    size     = 12,
    icon     = "",
    action   = "hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = \"maximized\", action = \"toggle\" })'"
})

-- Свернуть
hl.plugin.hyprbars.add_button({
    bg_color = "rgb(241, 196, 15)",
    fg_color = "rgb(0, 0, 0)",
    size     = 12,
    icon     = "",
    action   = "hyprctl dispatch 'hl.dsp.window.move({ workspace = \"special:minimized\", follow = false })'"
})

-- Закрыть
hl.plugin.hyprbars.add_button({
    bg_color = "rgb(231, 76, 60)",
    fg_color = "rgb(0, 0, 0)",
    size     = 12,
    icon     = "",
    action   = "hyprctl dispatch 'hl.dsp.window.close()'"
})
end -- hyprbars

-- Безопасный доступ к hyprtasking: если плагин не загружен, вызовы ничего не делают (без runtime error)
local HT_DUMMY = setmetatable({}, { __index = function() return function() return false end end })
local function HT() return hl.plugin.hyprtasking or HT_DUMMY end


-- Start daemon on login
hl.exec_cmd("snappy-switcher --daemon")

-- Alt+Tab (standard MRU)
hl.bind("ALT + Tab", hl.dsp.exec_cmd("snappy-switcher next --mod alt"))

-- Super+Tab (workspace-filtered)
hl.bind("SUPER + TAB", hl.dsp.exec_cmd("snappy-switcher next --workspace --mod super"))


--hz--




hl.config({
    decoration = {
        wobble = {
            enabled = true,

            mesh = 12,
            stiffness = 200,
            damping = 12,
            mass = 1,
            intensity = 0.2,
        },
    },
})





-- Функция для toggle xray в зависимости от состояния hyprtasking
-- xray=true мешает рендерингу воркспейсов — показываются пустые квадраты вместо содержимого
local function hyprtasking_xray_on_open()
    -- Проверяем будет ли открыт обзор после тоггла
    if HT().is_active() then
        -- Был открыт — значит тоггл его закроет, включим xray
        hl.config({ decoration = { blur = { xray = true } } })
    else
        -- Был закрыт — значит тоггл его откроет, отключаем xray
        hl.config({ decoration = { blur = { xray = false } } })
    end
end

hl.bind("SUPER + TAB", function()
    HT().toggle("cursor")
    hyprtasking_xray_on_open()
end)
hl.bind("SUPER + SPACE", function()
    HT().toggle("all")
    hyprtasking_xray_on_open()
end)

-- escape closes the overview if it's open
hl.bind("escape", function()
  if HT().is_active() then
    HT().toggle('all')
    -- Закрыли обзор — включаем xray обратно
    hl.config({ decoration = { blur = { xray = true } } })
  end
end, { non_consuming = true })

hl.bind("SUPER + X", function() HT().killhovered() end)

hl.bind("SUPER + H", function() HT().move("left") end)
-- SUPER+J: hyprtasking move disabled — barToggle (hide/show top panel) is used instead
-- hl.bind("SUPER + J", function() HT().move("down") end)
hl.bind("SUPER + K", function() HT().move("up") end)
-- SUPER+L переназначен на SUPER+CTRL+L чтобы не конфликтовать с блокировкой экрана (loginctl lock-session)
hl.bind("SUPER + CTRL + L", function() HT().move("right") end)

hl.bind("SUPER + A", function() HT().move("out") end)
-- SUPER+SHIFT+A отключён для hyprtasking movewindow — оставлен только Google Lens
-- hl.bind("SUPER + SHIFT + A", function() HT().movewindow("out") end)

hl.bind("SUPER + CTRL + 1", function() HT().setlayer(1) end)
hl.bind("SUPER + CTRL + 2", function() HT().setlayer(2) end)

if hl.plugin.hyprtasking then
hl.config({
  plugin = {
    hyprtasking = {
      layout = "grid",

      gap_size = 65,
      bg_color = 0xff1a1a2e,  -- тёмный фон пока грузятся превью
      border_size = 3,
      -- border_color не поддерживается в текущей версии hyprtasking
      exit_on_hovered = false,
      warp_on_move_window = 1,
      close_overview_on_reload = false,

    --   -- for other mouse buttons see <linux/input-event-codes.h>
    drag_button = 0x111,   -- правая кнопка мыши — перетаскивание
    select_button = 0x110, -- левая кнопка мыши — выбор

      jump = {
        enabled = true,
        show_workspace_names = false,
        label_color = 0xffffffff,
        label_background = 0x000000cc,
        label_size = 28,
      },

      gestures = {
        enabled = true,
        move_fingers = 3,
        move_distance = 300,
        open_fingers = 4,
        open_distance = 300,
        open_positive = true,
      },

      grid = {
        rows = 3,
        cols = 3,
        loop = false,
        layers = 2,
        loop_layers = true,
        gaps_use_aspect_ratio = true,
      },

      linear = {
        top = false,
        height = 400,
        scroll_speed = 1.0,
        blur = false,
      }
    }
  },
})
end -- hyprtasking

-- Win alone toggles hyprtasking, and only once: on release.
-- Press just arms it. Holding does not repeat. Another key while Win is held
-- clears the arm (keybinds.lua interrupt), so a shortcut does not also open the overview.
_G.hyprtaskingSuperAlone = false

hl.bind("SUPER_L", function()
    _G.hyprtaskingSuperAlone = true
end, { transparent = true, non_consuming = true, ignore_mods = true })

hl.bind("SUPER_L", function()
    if not _G.hyprtaskingSuperAlone then
        return
    end
    _G.hyprtaskingSuperAlone = false
    -- A keybind preset may change what Win alone does (Windows-like: search, stock Hyprland: nothing)
    if _G.sheeshWinAlone then return _G.sheeshWinAlone() end
    HT().toggle("all")
    hyprtasking_xray_on_open()
end, { release = true, transparent = true, non_consuming = true, ignore_mods = true })

-- Same action as Win alone, callable from outside: hyprctl eval "hyprtaskingToggleAll()"
-- Used by the Quickshell taskbar "apps" button next to search.
_G.hyprtaskingToggleAll = function()
    HT().toggle("all")
    hyprtasking_xray_on_open()
end


-- hyprpm
hl.on("hyprland.start", function ()
    hl.exec_cmd("hyprpm reload -n && hyprctl reload");  -- reload, чтобы применились настройки плагинов
end);


if hl.plugin.hyprliquid then

    -- KITTY: Dark Blue Liquid Glass
hl.window_rule({
    name = "kitty-liquid-glass",
    match = { class = "kitty" },

    border_size = 0,
    no_blur = true,
    no_shadow = true,

    ["hyprliquid:effect"] = "liquid_glass",
    ["hyprliquid:tint_color"] = "rgba(0x1a, 0x1b, 0x26, 0.25)",
    ["hyprliquid:highlight_style"] = 4,
    ["hyprliquid:glass_dispersion"] = true,
    ["hyprliquid:rounding_lua"] = 20,
})
    -- DOLPHIN: Dark Mica
    hl.window_rule({
        name = "dolphin-mica",
        match = { class = "^org.kde.dolphin$" },

        ["hyprliquid:effect"] = "mica_alt",
        ["hyprliquid:color_scheme"] = "dark",
    })

end

hl.window_rule({
    match = {
        fullscreen_state_internal = 1,
    },
    rounding = 0,
})


