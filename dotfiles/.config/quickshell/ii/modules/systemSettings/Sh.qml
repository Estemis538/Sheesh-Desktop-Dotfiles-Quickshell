pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Tiny command runner: Sh.run("cmd", (out, code) => ...)  /  Sh.run(["prog", "arg"], cb)
Singleton {
    id: root
    Component {
        id: procC
        Process {
            id: p
            property var cb: null
            property string out: ""
            property int code: -1
            property bool outDone: false
            property bool exitDone: false
            function finish() {
                if (!outDone || !exitDone) return;
                const cb = p.cb, out = p.out, code = p.code;
                p.cb = null;
                Qt.callLater(() => { try { if (cb) cb(out, code); } catch (e) {} p.destroy(); });
            }
            stdout: StdioCollector {
                onStreamFinished: { p.out = text; p.outDone = true; p.finish(); }
            }
            onExited: (exitCode, exitStatus) => { p.code = exitCode; p.exitDone = true; p.finish(); }
        }
    }
    function run(cmd, cb) {
        const p = procC.createObject(root, { command: Array.isArray(cmd) ? cmd : ["bash", "-c", cmd], cb: cb ?? null });
        p.running = true;
    }
    function detached(cmd) {
        Quickshell.execDetached(Array.isArray(cmd) ? cmd : ["bash", "-c", cmd]);
    }
    /** Run a command in a terminal window (kitty), keeping it open at the end. */
    function terminal(cmd, title) {
        Quickshell.execDetached(["kitty", "--title", title ?? "Параметры", "bash", "-c",
            cmd + '; echo; read -n1 -s -r -p "Готово. Нажмите любую клавишу, чтобы закрыть…"']);
    }
    function q(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'"; }
}
