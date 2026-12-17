pragma Singleton
import QtQuick
import Quickshell

// Navigation + shared dialogs of the "Параметры" app
Singleton {
    id: root
    property string page: "home"
    // ~/.face (changed from «Учётные записи»); the counter busts the image cache
    property int avatarRev: 0
    readonly property string avatarPath: Quickshell.env("HOME") + "/.face" + (avatarRev > 0 ? "?" + avatarRev : "")
    property var history: []
    function open(p) {
        if (p === page) return;
        history = history.concat([page]);
        page = p;
    }
    function back() {
        if (history.length === 0) return;
        page = history[history.length - 1];
        history = history.slice(0, -1);
    }

    // Text prompt shown by the main window: SysApp.prompt({ title, text, placeholder, password, value, okText }, value => ...)
    signal promptRequested(var spec, var cb)
    function prompt(spec, cb) { promptRequested(spec, cb); }
    // Confirmation: SysApp.confirm({ title, text, okText, danger }, () => ...)
    signal confirmRequested(var spec, var cb)
    function confirm(spec, cb) { confirmRequested(spec, cb); }
    // Small message at the bottom of the window
    signal toastRequested(string text)
    function toast(t) { toastRequested(t); }

    // Sidebar categories. sub: pages reachable inside a category (for breadcrumbs and search)
    readonly property var categories: [
        { id: "home", title: "Главная", icon: "home", tint: "#7aa3f5" },
        { id: "system", title: "Система", icon: "computer", tint: "#7aa3f5", gap: true },
        { id: "devices", title: "Устройства", icon: "bluetooth", tint: "#9d8cf0" },
        { id: "network", title: "Сеть и интернет", icon: "wifi", tint: "#6cc4e8" },
        { id: "personalization", title: "Персонализация", icon: "palette", tint: "#e9a23b" },
        { id: "apps", title: "Приложения", icon: "apps", tint: "#c08cf0" },
        { id: "accounts", title: "Учётная запись", icon: "person", tint: "#4cc38a" },
        { id: "time", title: "Время и язык", icon: "schedule", tint: "#7aa3f5" },
        { id: "gaming", title: "Игры", icon: "sports_esports", tint: "#4cc38a" },
        { id: "accessibility", title: "Специальные возможности", icon: "accessibility_new", tint: "#6cc4e8" },
        { id: "privacy", title: "Конфиденциальность", icon: "shield", tint: "#a0a0a8" },
        { id: "update", title: "Обновления", icon: "sync", tint: "#7aa3f5" },
        { id: "linux", title: "Linux", icon: "terminal", tint: "#e8c74a", gap: true },
    ]
    // Every page: id -> { title, parent, icon, keywords }. File: "a/b" -> pages/ABPage.qml
    readonly property var pages: ({
        "home": { title: "Главная", keywords: "" },
        "system": { title: "Система", keywords: "" },
        "system/display": { title: "Экран", parent: "system", icon: "desktop_windows", keywords: "яркость разрешение частота масштаб ночной свет монитор герц ориентация" },
        "system/sound": { title: "Звук", parent: "system", icon: "volume_up", keywords: "громкость микрофон динамики наушники вывод ввод микшер приложения" },
        "system/notifications": { title: "Уведомления", parent: "system", icon: "notifications", keywords: "не беспокоить уведомления всплывающие" },
        "system/power": { title: "Питание", parent: "system", icon: "battery_full", keywords: "батарея режим питания энергосбережение сон экран выключение блокировка таймаут" },
        "system/storage": { title: "Память", parent: "system", icon: "hard_drive", keywords: "диск хранилище очистка кэш место корзина" },
        "system/multitasking": { title: "Многозадачность", parent: "system", icon: "view_quilt", keywords: "рабочие столы обзор окна фокус мышь раскладка dwindle master" },
        "system/clipboard": { title: "Буфер обмена", parent: "system", icon: "content_paste", keywords: "история буфер копировать cliphist" },
        "system/about": { title: "О системе", parent: "system", icon: "info", keywords: "имя компьютера процессор видеокарта оперативная ядро характеристики переименовать" },
        "devices": { title: "Устройства", keywords: "bluetooth блютуз наушники подключить" },
        "devices/mouse": { title: "Мышь и тачпад", parent: "devices", icon: "mouse", keywords: "мышь тачпад чувствительность прокрутка касание ускорение" },
        "devices/keyboard": { title: "Клавиатура", parent: "devices", icon: "keyboard", keywords: "раскладка повтор клавиш язык ввода переключение" },
        "devices/printers": { title: "Принтеры и сканеры", parent: "devices", icon: "print", keywords: "принтер печать cups сканер" },
        "network": { title: "Сеть и интернет", keywords: "wifi вайфай ethernet vpn самолёт подключения точки доступа" },
        "personalization": { title: "Персонализация", keywords: "" },
        "personalization/background": { title: "Фон", parent: "personalization", icon: "wallpaper", keywords: "обои фон картинка" },
        "personalization/colors": { title: "Цвета", parent: "personalization", icon: "palette", keywords: "тёмная светлая тема цвет акцент прозрачность схема" },
        "personalization/windows": { title: "Окна", parent: "personalization", icon: "select_window", keywords: "отступы скругление рамка размытие анимации тени hyprland прозрачность" },
        "personalization/shell": { title: "Панель и рабочий стол", parent: "personalization", icon: "bottom_app_bar", keywords: "панель задач док бар виджеты оболочка обзор" },
        "personalization/lock": { title: "Экран блокировки", parent: "personalization", icon: "lock", keywords: "блокировка экран размытие часы" },
        "personalization/fonts": { title: "Шрифты", parent: "personalization", icon: "font_download", keywords: "шрифт font" },
        "apps": { title: "Приложения", keywords: "" },
        "apps/installed": { title: "Установленные", parent: "apps", icon: "apps", keywords: "удалить программы список" },
        "apps/defaults": { title: "По умолчанию", parent: "apps", icon: "app_registration", keywords: "браузер файловый менеджер по умолчанию открывать" },
        "apps/startup": { title: "Автозагрузка", parent: "apps", icon: "rocket_launch", keywords: "автозапуск при входе" },
        "accounts": { title: "Учётная запись", keywords: "пользователь пароль аватар группы имя" },
        "time": { title: "Время и язык", keywords: "дата время часовой пояс язык регион синхронизация формат" },
        "gaming": { title: "Игры", keywords: "игровой режим steam vrr тиринг производительность gamemode" },
        "accessibility": { title: "Специальные возможности", keywords: "курсор лупа увеличение анимации размер экранная клавиатура" },
        "privacy": { title: "Конфиденциальность", keywords: "брандмауэр файрвол ufw микрофон камера буфер обмена недавние файлы" },
        "update": { title: "Обновления", keywords: "обновления pacman aur flatpak прошивки" },
        "linux": { title: "Linux", keywords: "" },
        "linux/services": { title: "Службы", parent: "linux", icon: "settings_applications", keywords: "systemd службы демоны запуск остановка" },
        "linux/logs": { title: "Журналы", parent: "linux", icon: "receipt_long", keywords: "journalctl ошибки логи" },
        "linux/packages": { title: "Пакеты", parent: "linux", icon: "inventory_2", keywords: "pacman aur сироты кэш пакетов flatpak" },
        "linux/boot": { title: "Ядро и загрузка", parent: "linux", icon: "memory", keywords: "ядро загрузка systemd-analyze модули параметры" },
        "linux/hyprland": { title: "Hyprland", parent: "linux", icon: "water_drop", keywords: "hyprland конфиг перезагрузить ошибки" },
        "linux/hardware": { title: "Датчики", parent: "linux", icon: "thermostat", keywords: "температура датчики частота governor zram подкачка процессор" },
    })
    function categoryOf(p) {
        const parts = p.split("/");
        return parts[0];
    }
}
