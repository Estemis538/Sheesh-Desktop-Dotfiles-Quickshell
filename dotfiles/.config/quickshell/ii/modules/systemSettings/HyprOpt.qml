pragma Singleton
import QtQuick
import Quickshell
import qs.services

// Read Hyprland options and write persistent overrides (shellOverrides/main.lua, applied on save by Hyprland).
//   HyprOpt.get(["general:gaps_in", "decoration:rounding"], vals => vals["decoration:rounding"])
//   HyprOpt.set("decoration:rounding", 12)
Singleton {
    id: root
    signal changed
    function parse(o) {
        if (o.int !== undefined) return o.int;
        if (o.float !== undefined) return o.float;
        if (o.bool !== undefined) return o.bool;
        if (o.str !== undefined) return o.str === "[[EMPTY]]" ? "" : o.str;
        if (o.css !== undefined) return parseInt(o.css.split(" ")[0]);
        if (o.custom !== undefined) return o.custom;
        return null;
    }
    function get(opts, cb) {
        const cmd = opts.map(o => `hyprctl getoption ${Sh.q(o)} -j 2>/dev/null || echo '{}'; echo '\x1e'`).join(";");
        Sh.run(cmd, out => {
            const res = {};
            out.split("\x1e").forEach((chunk, i) => {
                if (i >= opts.length) return;
                try { res[opts[i]] = root.parse(JSON.parse(chunk)); } catch (e) { res[opts[i]] = null; }
            });
            cb(res);
        });
    }
    function set(key, value) {
        HyprlandConfig.set(key, String(value));
        changeTimer.restart();
    }
    function setMany(map) {
        const m = {};
        for (const k in map) m[k] = String(map[k]);
        HyprlandConfig.setMany(m);
        changeTimer.restart();
    }
    function reset(key) {
        HyprlandConfig.reset(key);
        changeTimer.restart();
    }
    function resetMany(keys) {
        HyprlandConfig.resetMany(keys);
        changeTimer.restart();
    }
    Timer { id: changeTimer; interval: 700; onTriggered: root.changed() }
}
