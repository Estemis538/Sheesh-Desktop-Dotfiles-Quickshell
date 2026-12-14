pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.modules.common
import qs.modules.common.functions

/**
 * Screen time tracker: counts how long each app is focused.
 * Ticks every few seconds, adds the time to the focused app's class.
 * Doesn't count while idle (no input for idleMinutes, respects idle inhibitors
 * so videos still count) or while the screen is locked.
 *
 * Data: ~/.local/state/quickshell/user/screentime.json
 *   { "days": { "2026-12-14": { "apps": { "firefox": 3600 }, "hours": [24 x seconds] } } }
 */
Singleton {
    id: root

    readonly property string filePath: FileUtils.trimFileProtocol(`${Directories.state}/user/screentime.json`)
    readonly property int tickSeconds: 5
    readonly property int keepDays: 90
    readonly property int idleMinutes: 5

    property var days: ({})
    property bool loaded: false
    // Only the main shell tracks & writes. Other processes (widget manager) just read.
    property bool tracking: false
    property int revision: 0 // bumped on every change so bindings re-evaluate

    readonly property string currentApp: {
        const id = ToplevelManager.activeToplevel?.appId ?? "";
        return id.toLowerCase();
    }
    readonly property bool counting: tracking && loaded && currentApp !== "" && !GlobalStates.screenLocked && !idleMonitor.isIdle

    function load() { root.tracking = true; } // called from shell.qml: this process is the tracker

    function dateKey(d) {
        const y = d.getFullYear();
        const m = String(d.getMonth() + 1).padStart(2, "0");
        const day = String(d.getDate()).padStart(2, "0");
        return `${y}-${m}-${day}`;
    }
    function daysAgoKey(n) {
        const d = new Date();
        d.setHours(12, 0, 0, 0);
        d.setDate(d.getDate() - n);
        return dateKey(d);
    }

    // ── Queries (read `revision` so bindings update) ──────────────
    function dayData(key) {
        root.revision;
        return root.days[key] ?? { apps: {}, hours: [] };
    }
    function dayTotal(key) {
        const apps = dayData(key).apps;
        return Object.values(apps).reduce((a, b) => a + b, 0);
    }
    // [{ app, seconds }] sorted desc, over the last `n` days (n=1 → today)
    function topApps(n, limit) {
        root.revision;
        const sum = {};
        for (let i = 0; i < n; i++) {
            const apps = dayData(daysAgoKey(i)).apps;
            for (const k in apps) sum[k] = (sum[k] ?? 0) + apps[k];
        }
        return Object.entries(sum).map(([app, seconds]) => ({ app, seconds })).sort((a, b) => b.seconds - a.seconds).slice(0, limit ?? 100);
    }
    function hoursOf(key) {
        const h = dayData(key).hours ?? [];
        const out = [];
        for (let i = 0; i < 24; i++) out.push(h[i] ?? 0);
        return out;
    }
    // [{ key, label, seconds }] oldest → newest
    function lastDays(n) {
        root.revision;
        const names = ["Вс", "Пн", "Вт", "Ср", "Чт", "Пт", "Сб"];
        const out = [];
        for (let i = n - 1; i >= 0; i--) {
            const key = daysAgoKey(i);
            const d = new Date(key + "T12:00:00");
            out.push({ key, label: i === 0 ? "Сег" : names[d.getDay()], seconds: dayTotal(key) });
        }
        return out;
    }

    function formatDuration(sec) {
        sec = Math.round(sec);
        const h = Math.floor(sec / 3600);
        const m = Math.floor((sec % 3600) / 60);
        if (h > 0) return m > 0 ? `${h} ч ${m} мин` : `${h} ч`;
        if (m > 0) return `${m} мин`;
        return sec > 0 ? "< 1 мин" : "0 мин";
    }

    function resetToday() {
        if (!root.tracking) {
            Quickshell.execDetached(["qs", "-c", "ii", "ipc", "call", "screentime", "resetToday"]);
            return;
        }
        const d = Object.assign({}, root.days);
        delete d[dateKey(new Date())];
        root.days = d;
        root.revision++;
        save();
    }

    // ── Tracking ──────────────────────────────────────────────────
    IdleMonitor {
        id: idleMonitor
        timeout: root.idleMinutes * 60
        respectInhibitors: true
    }

    Timer {
        interval: root.tickSeconds * 1000
        running: root.counting
        repeat: true
        onTriggered: {
            const now = new Date();
            const key = root.dateKey(now);
            const day = root.days[key] ?? { apps: {}, hours: [] };
            day.apps[root.currentApp] = (day.apps[root.currentApp] ?? 0) + root.tickSeconds;
            if (!day.hours || day.hours.length !== 24) {
                const h = day.hours ?? [];
                day.hours = [];
                for (let i = 0; i < 24; i++) day.hours.push(h[i] ?? 0);
            }
            day.hours[now.getHours()] += root.tickSeconds;
            root.days[key] = day;
            root.revision++;
            root.dirty = true;
        }
    }

    property bool dirty: false
    Timer {
        interval: 60 * 1000
        running: root.loaded && root.tracking
        repeat: true
        onTriggered: if (root.dirty) root.save()
    }

    function prune() {
        const cutoff = daysAgoKey(root.keepDays);
        for (const k of Object.keys(root.days)) if (k < cutoff) delete root.days[k];
    }

    function save() {
        if (!root.loaded || !root.tracking) return;
        prune();
        root.dirty = false;
        dataFile.setText(JSON.stringify({ days: root.days }));
    }

    FileView {
        id: dataFile
        path: root.filePath
        blockLoading: false
        // Readers follow the tracker's saves
        watchChanges: !root.tracking
        onFileChanged: reload()
        onLoaded: {
            try {
                root.days = JSON.parse(dataFile.text()).days ?? {};
            } catch (e) {
                console.warn("[ScreenTime] Bad data file, starting fresh:", e);
                root.days = {};
            }
            root.loaded = true;
            root.revision++;
        }
        onLoadFailed: (error) => {
            if (error === FileViewError.FileNotFound) {
                root.days = {};
                root.loaded = true;
                root.save();
            } else {
                console.warn("[ScreenTime] Failed to load data:", error);
            }
        }
    }

    Component.onDestruction: if (root.dirty) save()

    IpcHandler {
        target: "screentime"
        function resetToday(): void { root.resetToday(); }
    }
}
