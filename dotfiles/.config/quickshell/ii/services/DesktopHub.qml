pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import qs.modules.common.functions
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick

/**
 * Data and actions for the Desktop Hub widget: quick-launch apps, workspace
 * presets, and pinnable notes. Persisted as one JSON file, same mechanism as
 * Todo.qml/DesktopShortcuts.qml. Tasks are handled by the existing Todo
 * service, and music/notifications by MprisController/Notifications - this
 * singleton only owns the data that has nowhere else to live.
 */
Singleton {
    id: root

    property var filePath: Directories.desktopHubPath
    property bool loaded: false

    property list<var> quickApps: []
    property list<var> presets: [] // { name, icon, apps: [{ command, workspace }] }
    property list<var> notes: [] // { text, pinned }

    function save() {
        if (!root.loaded) return; // Avoid wiping the file before the initial load finishes
        const data = {
            quickApps: root.quickApps,
            presets: root.presets,
            notes: root.notes,
        };
        hubFileView.setText(JSON.stringify(data, null, 2));
        // The Widget Manager (widget-manager.qml) edits this data from a
        // separate process, so poke the main shell to reload after every
        // save - otherwise quick apps/presets/notes added there never show
        // up on the live desktop widget until the shell is restarted.
        // (Harmless no-op loop-back if save() itself runs in the main shell.)
        Quickshell.execDetached(["qs", "-c", "ii", "ipc", "call", "desktopHub", "reload"]);
    }

    function refresh() {
        hubFileView.reload();
    }

    // Reorders a list, moving the item at fromIndex to toIndex. Shared by
    // quick apps, presets, preset apps, and notes.
    function _reordered(list, fromIndex, toIndex) {
        if (fromIndex < 0 || fromIndex >= list.length || toIndex < 0 || toIndex >= list.length || fromIndex === toIndex)
            return list;
        const newList = list.slice(0);
        const [moved] = newList.splice(fromIndex, 1);
        newList.splice(toIndex, 0, moved);
        return newList;
    }

    // ── Quick Apps ───────────────────────────────────────────────
    function addQuickApp(app) {
        root.quickApps = [...root.quickApps, Object.assign({ name: "", icon: "", command: "" }, app)];
        root.save();
    }
    function updateQuickApp(index, app) {
        if (index < 0 || index >= root.quickApps.length) return;
        const list = root.quickApps.slice(0);
        list[index] = Object.assign({}, list[index], app);
        root.quickApps = list;
        root.save();
    }
    function removeQuickApp(index) {
        if (index < 0 || index >= root.quickApps.length) return;
        const list = root.quickApps.slice(0);
        list.splice(index, 1);
        root.quickApps = list;
        root.save();
    }
    function reorderQuickApp(fromIndex, toIndex) {
        root.quickApps = root._reordered(root.quickApps, fromIndex, toIndex);
        root.save();
    }
    function launchQuickApp(app) {
        if (!app || !app.command) return;
        Quickshell.execDetached(["bash", "-c", app.command]);
    }

    // ── Workspace Presets ────────────────────────────────────────
    function addPreset(preset) {
        root.presets = [...root.presets, Object.assign({ name: "", icon: "", apps: [] }, preset)];
        root.save();
    }
    function updatePreset(index, preset) {
        if (index < 0 || index >= root.presets.length) return;
        const list = root.presets.slice(0);
        list[index] = Object.assign({}, list[index], preset);
        root.presets = list;
        root.save();
    }
    function removePreset(index) {
        if (index < 0 || index >= root.presets.length) return;
        const list = root.presets.slice(0);
        list.splice(index, 1);
        root.presets = list;
        root.save();
    }
    function reorderPreset(fromIndex, toIndex) {
        root.presets = root._reordered(root.presets, fromIndex, toIndex);
        root.save();
    }

    function addPresetApp(presetIndex, app) {
        if (presetIndex < 0 || presetIndex >= root.presets.length) return;
        const list = root.presets.slice(0);
        const preset = Object.assign({}, list[presetIndex]);
        preset.apps = [...(preset.apps || []), Object.assign({ command: "", workspace: 1 }, app)];
        list[presetIndex] = preset;
        root.presets = list;
        root.save();
    }
    function updatePresetApp(presetIndex, appIndex, app) {
        if (presetIndex < 0 || presetIndex >= root.presets.length) return;
        const list = root.presets.slice(0);
        const preset = Object.assign({}, list[presetIndex]);
        const apps = (preset.apps || []).slice(0);
        if (appIndex < 0 || appIndex >= apps.length) return;
        apps[appIndex] = Object.assign({}, apps[appIndex], app);
        preset.apps = apps;
        list[presetIndex] = preset;
        root.presets = list;
        root.save();
    }
    function removePresetApp(presetIndex, appIndex) {
        if (presetIndex < 0 || presetIndex >= root.presets.length) return;
        const list = root.presets.slice(0);
        const preset = Object.assign({}, list[presetIndex]);
        const apps = (preset.apps || []).slice(0);
        if (appIndex < 0 || appIndex >= apps.length) return;
        apps.splice(appIndex, 1);
        preset.apps = apps;
        list[presetIndex] = preset;
        root.presets = list;
        root.save();
    }
    function reorderPresetApp(presetIndex, fromIndex, toIndex) {
        if (presetIndex < 0 || presetIndex >= root.presets.length) return;
        const list = root.presets.slice(0);
        const preset = Object.assign({}, list[presetIndex]);
        preset.apps = root._reordered(preset.apps || [], fromIndex, toIndex);
        list[presetIndex] = preset;
        root.presets = list;
        root.save();
    }

    // Launches every app in the preset onto its configured workspace, without
    // switching the currently focused workspace. This Hyprland build parses
    // dispatch strings as Lua (see hl.dsp.* usage throughout the codebase),
    // so plain "exec ..." dispatch strings are not valid here - confirmed
    // working native call is hl.dsp.exec_cmd(cmd, { workspace = N }).
    function launchPreset(preset) {
        if (!preset || !preset.apps) return;
        for (const app of preset.apps) {
            if (!app.command) continue;
            const escaped = StringUtils.luaSingleQuoteEscape(app.command);
            const ws = parseInt(app.workspace) || 1;
            Hyprland.dispatch(`hl.dsp.exec_cmd('${escaped}', {workspace = ${ws}})`);
        }
    }

    // ── Notes ────────────────────────────────────────────────────
    function addNote(note) {
        root.notes = [...root.notes, Object.assign({ text: "", pinned: false }, note)];
        root.save();
    }
    function updateNote(index, note) {
        if (index < 0 || index >= root.notes.length) return;
        const list = root.notes.slice(0);
        list[index] = Object.assign({}, list[index], note);
        root.notes = list;
        root.save();
    }
    function removeNote(index) {
        if (index < 0 || index >= root.notes.length) return;
        const list = root.notes.slice(0);
        list.splice(index, 1);
        root.notes = list;
        root.save();
    }
    function toggleNotePinned(index) {
        if (index < 0 || index >= root.notes.length) return;
        const list = root.notes.slice(0);
        list[index] = Object.assign({}, list[index], { pinned: !list[index].pinned });
        root.notes = list;
        root.save();
    }
    function reorderNote(fromIndex, toIndex) {
        root.notes = root._reordered(root.notes, fromIndex, toIndex);
        root.save();
    }

    Component.onCompleted: refresh()

    // Lets a separate process (the Widget Manager) tell this instance to
    // pick up changes it just wrote to the shared JSON file, via
    // `qs -c ii ipc call desktopHub reload` (see save() above).
    IpcHandler {
        target: "desktopHub"

        function reload(): void {
            root.refresh();
        }
    }

    FileView {
        id: hubFileView
        path: Qt.resolvedUrl(root.filePath)
        onLoaded: {
            try {
                const data = JSON.parse(hubFileView.text());
                root.quickApps = data.quickApps || [];
                root.presets = data.presets || [];
                root.notes = data.notes || [];
            } catch (e) {
                console.log("[DesktopHub] Parse error: " + e);
            }
            root.loaded = true;
            console.log("[DesktopHub] File loaded");
        }
        onLoadFailed: (error) => {
            if (error == FileViewError.FileNotFound) {
                console.log("[DesktopHub] File not found, creating new file.");
                root.quickApps = [];
                root.presets = [];
                root.notes = [];
                root.loaded = true;
                root.save();
            } else {
                console.log("[DesktopHub] Error loading file: " + error);
            }
        }
    }
}
