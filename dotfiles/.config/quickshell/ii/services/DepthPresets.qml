pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import Quickshell
import Quickshell.Io
import QtQuick

/**
 * Depth Effect presets: saved pairs of photos (full + subject) together with the clock settings.
 * Shared by the settings page and the desktop right-click menu.
 * IPC: qs -c ii ipc call depthEffect next | previous | apply <name> | off
 */
Singleton {
    id: root

    readonly property var cfg: Config.options.background.depthEffect
    readonly property var presets: cfg.presets ?? []
    readonly property var activePreset: presets.find(p => p.id === cfg.activePreset) ?? null

    // Clock options stored in a preset (the photos are stored separately)
    readonly property var keys: ["x", "y", "size", "layout", "style", "font", "weight", "letterSpacing",
        "dateScale", "dateGap", "lineGap", "showDate", "use24h", "leadingZero", "colorMode", "customColor",
        "gradientPreset", "opacity", "shadow", "rim", "showWhenLocked"]

    // True for a moment after a preset is applied, so the settings page doesn't auto-save midway
    property bool applying: false

    function currentSettings() {
        const o = {};
        for (const k of keys)
            o[k] = cfg[k];
        return o;
    }

    function apply(p) {
        if (!p)
            return;
        applying = true;
        const s = p.settings ?? {};
        for (const k of keys)
            if (s[k] !== undefined)
                cfg[k] = s[k];
        cfg.backgroundPath = p.backgroundPath;
        cfg.foregroundPath = p.foregroundPath;
        cfg.activePreset = p.id;
        cfg.enable = true;
        if (p.backgroundPath !== Config.options.background.wallpaperPath) {
            // Let the config write land before switchwall rewrites the file
            wallpaperTimer.path = p.backgroundPath;
            wallpaperTimer.restart();
        }
        applyingTimer.restart();
    }

    function applyById(id) {
        apply(presets.find(p => p.id === id));
    }

    function step(delta) {
        if (presets.length === 0)
            return;
        const i = presets.findIndex(p => p.id === cfg.activePreset);
        const next = i < 0 ? 0 : (i + delta + presets.length) % presets.length;
        apply(presets[next]);
    }

    function save(name) {
        const bg = cfg.backgroundPath || Config.options.background.wallpaperPath;
        const p = {
            id: "depth-" + Date.now(),
            name: (name ?? "").trim().length > 0 ? name.trim() : bg.split("/").pop().replace(/\.[^.]+$/, ""),
            backgroundPath: bg,
            foregroundPath: cfg.foregroundPath,
            settings: currentSettings()
        };
        cfg.presets = [...presets, p];
        cfg.activePreset = p.id;
        if (!cfg.backgroundPath)
            cfg.backgroundPath = bg;
    }

    // Write the current photos + clock settings into the active preset
    function updateActive() {
        const id = cfg.activePreset;
        if (!id || !activePreset)
            return;
        cfg.presets = presets.map(p => p.id !== id ? p : Object.assign({}, p, {
            backgroundPath: cfg.backgroundPath || Config.options.background.wallpaperPath,
            foregroundPath: cfg.foregroundPath,
            settings: currentSettings()
        }));
    }

    function remove(id) {
        cfg.presets = presets.filter(p => p.id !== id);
        if (cfg.activePreset === id)
            cfg.activePreset = "";
    }

    function rename(id, name) {
        if (!(name ?? "").trim())
            return;
        cfg.presets = presets.map(p => p.id !== id ? p : Object.assign({}, p, { name: name.trim() }));
    }

    Timer {
        id: wallpaperTimer
        property string path: ""
        interval: 700
        onTriggered: Wallpapers.apply(path)
    }
    Timer {
        id: applyingTimer
        interval: 500
        onTriggered: root.applying = false
    }

    IpcHandler {
        target: "depthEffect"

        function next(): void {
            root.step(1);
        }
        function previous(): void {
            root.step(-1);
        }
        function apply(name: string): void {
            root.apply(root.presets.find(p => p.name === name));
        }
        function off(): void {
            root.cfg.enable = false;
        }
    }
}
