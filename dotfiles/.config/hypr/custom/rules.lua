
--Kitty--
hl.window_rule({
  match = {class = "kitty"},
  float = 1,
  size = {700 ,420},
  center = on,
  border_color = "rgba(F0EDE550)",
  border_size = 1,  
--opacity = "0.9 override 0.9 override 1 override",--
})


--Dolphin--
hl.window_rule({
  match = {class = "org.kde.dolphin"},
  float = 1,
  size = {820,600},
  center = on,
--  opacity = "0.9 override 0.9 override",--
})

--Cachy-Os-hello
hl.window_rule({
  match = {class = "org.cachyos.hello"},
  float = 1,
  center = on,
})

--Установщик пакетов CachyOS--
--Cachy-Os-hello
hl.window_rule({
  match = {title = "Установщик пакетов CachyOS"},
  float = 1,
  center = on,
})


--MissionCenter--
hl.window_rule({
  match = {class = "io.missioncenter.MissionCenter"},
  float = 1,
  center = on,
  size = {1335,750},
})

-- Глобальное правило: все окна плавающие
hl.window_rule({
  match = { class = ".*" },
  float = true,
})

-- Kitty: фиксированный размер (после глобального правила, чтобы перебить его)
hl.window_rule({
  match = {class = "kitty"},
  size = {700, 420},
  center = true,
})

hl.window_rule({
  -- not for PiP and Firefox's own dialogs (they have their own floating rules below)
  match = {class = "firefox", title = "negative:^(Картинка в картинке|Picture-in-Picture|Введите имя файла для сохранения.*|Вход – Google Аккаунты — Mozilla Firefox|Библиотека)$"},
  float = false,   -- overrides the global "all windows float" rule: tiled
  maximize = true, -- + maximized: fills the screen, the panel stays visible
})

-- Для окна "Создание папки"
hl.window_rule({
  match = { 
    class = "org.freedesktop.impl.portal.desktop.kde", 
    title = "Создание папки" 
  },
  float = 1,
  center = true, -- или "on", в зависимости от вашей обертки
})

-- Для окна "Open Folder"
hl.window_rule({
  match = { 
    class = "org.freedesktop.impl.portal.desktop.kde", 
    title = "Open Folder" 
  },
  float = 1,
  center = true,
})

hl.window_rule({
  match = {
    class = "firefox",
    title = "^Введите имя файла для сохранения.*"
  },
  float = 1,
  center = true,
  size = {520,266},
})

hl.window_rule({
  match = {
    class = "firefox",
    title = "Вход – Google Аккаунты — Mozilla Firefox"
  },
  float = 1,
  center = true,
  size = {520,266},
})

hl.window_rule({
  match = {
    class = "firefox",
    title = "Библиотека",
  },
  float = 1,
  center = true,
})


hl.window_rule({
  match = {
    class = "code-oss",
  },
  float = false,   -- overrides the global "all windows float" rule: tiled
  maximize = true, -- + maximized: fills the screen, the panel stays visible
})


hl.window_rule({
  match = {
     class = "org.telegram.desktop",
   },
  float = false,   -- overrides the global "all windows float" rule: tiled
  maximize = true, -- + maximized: fills the screen, the panel stays visible
})


hl.window_rule({
  match = {
     class = "chromium",
   },
  float = false,   -- overrides the global "all windows float" rule: tiled
  maximize = true, -- + maximized: fills the screen, the panel stays visible
})


hl.window_rule({
  match = {
     class = "antigravity",
   },
  float = false,   -- overrides the global "all windows float" rule: tiled
  maximize = true, -- + maximized: fills the screen, the panel stays visible
})




-- Discord: main window big. The updater/splash ("Discord Updater") has the same class,
-- so it's excluded here; otherwise it gets stretched with its content stuck top-left.
hl.window_rule({
  match = {
     class = "discord",
     title = "negative:^(Discord Updater)$",
   },
  float = false,   -- overrides the global "all windows float" rule: tiled
  maximize = true, -- + maximized: fills the screen, the panel stays visible
})

-- Discord loading window: small, floating, centered (keeps its own size)
hl.window_rule({
  name = "discord-updater",
  match = {
     class = "discord",
     title = "^(Discord Updater)$",
   },
  float = true,
  center = true,
})


hl.window_rule({
  match = {
     class = "Espressif-IDE",
   },
  float = false,   -- overrides the global "all windows float" rule: tiled
  maximize = true, -- + maximized: fills the screen, the panel stays visible
})

hl.window_rule({
  match = {
    class = "firefox",
    title = "^(Картинка в картинке|Picture-in-Picture)$", -- Учитываем оба языка
  },
  float = true,
  pin = true,                   -- Закрепить окно на всех рабочих столах
  suppress_event = "maximize",  -- Игнорировать попытки Firefox развернуть окно
  size = { 630, 360 },
  move = { 2, 731 },
})

-- Окно управления ярлыками рабочего стола
hl.window_rule({
  match = {
    class = "org.quickshell",
    title = "^(Свойства ярлыка|Создать ярлык|Создать ярлык/папку)$",
  },
  float = 1,
  size = { 600, 700 },
  center = true,
})

-- Окно Spotify (исправленная версия)
hl.window_rule({
  match = {
    class = "^([Ss]potify)$",
  },
  float = true,
  opacity = "0.95 0.95",     -- Передаём как строку: "активное неактивное"
  size = { 1000, 650 },
  center = true,
})


hl.window_rule({
  match = {class = "zen"},
  float = false,   -- overrides the global "all windows float" rule: tiled
  maximize = true, -- + maximized: fills the screen, the panel stays visible
})

-- Окно, занимающее весь рабочий стол (единственное закреплённое окно), — без скругления углов.
-- Плавающие окна и окна рядом с другими остаются скруглёнными.
hl.window_rule({ match = { float = 0, workspace = "w[tv1]" }, rounding = 0, border_size = 0 })

-- Окна входа / загрузки Steam и Discord без hyprbars
if hl.plugin.hyprbars then
    hl.window_rule({
        name = "no-bar-login-windows",
        match = { title = "^(Sign in to Steam|Steam Sign In|Steam Login|Вход в Steam|Discord Updater)$" },
        ["hyprbars:no_bar"] = true,
    })
    hl.window_rule({
        name = "no-bar-steam-splash",
        match = { class = "^(steam)$", title = "^$" },
        ["hyprbars:no_bar"] = true,
    })
end

-- Окно «Виджеты» (менеджер виджетов): плавающее, по центру, сплошной фон без размытия
hl.window_rule({
  match = {
    class = "org.quickshell",
    title = "^(Виджеты)$",
  },
  float = true,
  center = true,
  no_blur = true,
})
