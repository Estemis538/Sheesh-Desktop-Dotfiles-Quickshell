-- Интеграция с NVIDIA в Wayland
hl.env("LIBVA_DRIVER_NAME", "nvidia")
hl.env("XDG_SESSION_TYPE", "wayland")
-- GBM_BACKEND=nvidia-drm УДАЛЕНО: с NVIDIA 545+ open kernel module эта переменная
-- вызывает race condition в nv_drm_atomic_commit при unlock (зависание десктопа)
hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")

-- Аппаратное ускорение видео (требует libva-nvidia-driver)
hl.env("NVD_BACKEND", "direct")

-- Принудительный запуск Qt и Gtk приложений в Wayland режиме
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("GDK_BACKEND", "wayland,x11,*")

-- Лечим мерцание в Electron-приложениях (Discord, VS Code, Spotify)
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

-- WLR_NO_HARDWARE_CURSORS УДАЛЕНО: неактуально для Hyprland+Aquamarine
-- Aquamarine сам управляет hardware cursors. С NVIDIA 620 они работают корректно.
