pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

/*
 * Extra system numbers for the desktop widgets (network speed, disk, temperature, GPU, uptime).
 * Polls only while some widget uses it: widgets do `users++` / `users--` (gpuUsers for the GPU,
 * because waking a sleeping laptop dGPU costs battery).
 */
Singleton {
    id: root

    property int users: 0
    property int gpuUsers: 0
    readonly property bool active: users > 0
    readonly property int historyLength: 40

    // network, bytes per second
    property real netDown: 0
    property real netUp: 0
    property list<real> netDownHistory: []
    property list<real> netUpHistory: []
    property var _lastNet: null

    // cpu
    property real cpuTemp: 0        // °C, 0 = unknown
    property real cpuFreq: 0        // GHz (average)
    property string loadAvg: ""
    property string _tempPath: ""

    // disk "/"
    property real diskUsed: 0
    property real diskTotal: 1
    readonly property real diskUsedPercentage: diskTotal > 0 ? diskUsed / diskTotal : 0

    // misc
    property real uptime: 0         // seconds
    property string hostname: ""
    property string kernel: ""

    // gpu (NVIDIA)
    property bool gpuAvailable: false
    property bool gpuAsleep: false
    property real gpuUtil: 0        // 0..1
    property real gpuTemp: 0
    property real gpuMemUsed: 0     // MiB
    property real gpuMemTotal: 1
    property string gpuName: ""

    function formatBytes(b) {
        if (b < 1024) return Math.round(b) + " Б";
        if (b < 1024 * 1024) return (b / 1024).toFixed(b < 10240 ? 1 : 0) + " КБ";
        if (b < 1024 * 1024 * 1024) return (b / 1048576).toFixed(1) + " МБ";
        return (b / 1073741824).toFixed(1) + " ГБ";
    }
    function formatSpeed(b) { return formatBytes(b) + "/с"; }
    function formatUptime(s) {
        const d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60);
        if (d > 0) return d + " д " + h + " ч";
        if (h > 0) return h + " ч " + m + " мин";
        return m + " мин";
    }
    function push(list, v) {
        const l = list.slice();
        l.push(v);
        while (l.length > historyLength) l.shift();
        return l;
    }

    FileView { id: netFile; path: "/proc/net/dev" }
    FileView { id: uptimeFile; path: "/proc/uptime" }
    FileView { id: loadFile; path: "/proc/loadavg" }
    FileView { id: cpuinfoFile; path: "/proc/cpuinfo" }
    FileView { id: tempFile; path: root._tempPath }
    FileView { id: hostFile; path: "/proc/sys/kernel/hostname"; blockLoading: true }
    FileView { id: kernelFile; path: "/proc/sys/kernel/osrelease"; blockLoading: true }

    Component.onCompleted: {
        hostname = hostFile.text().trim();
        kernel = kernelFile.text().trim();
    }

    Timer {
        interval: 2000
        running: root.active
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            // network
            netFile.reload();
            let rx = 0, tx = 0;
            for (const line of netFile.text().split("\n").slice(2)) {
                const m = line.trim().split(/[:\s]+/);
                if (m.length < 10 || m[0] === "lo") continue;
                rx += Number(m[1]);
                tx += Number(m[9]);
            }
            const now = Date.now();
            if (root._lastNet) {
                const dt = (now - root._lastNet.t) / 1000;
                root.netDown = Math.max(0, (rx - root._lastNet.rx) / dt);
                root.netUp = Math.max(0, (tx - root._lastNet.tx) / dt);
                root.netDownHistory = root.push(root.netDownHistory, root.netDown);
                root.netUpHistory = root.push(root.netUpHistory, root.netUp);
            }
            root._lastNet = { rx: rx, tx: tx, t: now };

            uptimeFile.reload();
            root.uptime = Number(uptimeFile.text().split(" ")[0]) || 0;
            loadFile.reload();
            root.loadAvg = loadFile.text().split(" ").slice(0, 3).join("  ");
            cpuinfoFile.reload();
            const mhz = cpuinfoFile.text().match(/cpu MHz\s*:\s*([\d.]+)/g) ?? [];
            if (mhz.length) root.cpuFreq = mhz.map(s => Number(s.split(":")[1])).reduce((a, b) => a + b, 0) / mhz.length / 1000;
            if (root._tempPath !== "") {
                tempFile.reload();
                root.cpuTemp = (Number(tempFile.text()) || 0) / 1000;
            }
        }
    }

    // Disk usage changes slowly
    Timer {
        interval: 30000
        running: root.active
        repeat: true
        triggeredOnStart: true
        onTriggered: { diskProc.running = false; diskProc.running = true; }
    }
    Process {
        id: diskProc
        command: ["df", "-B1", "--output=used,size", "/"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.trim().split("\n")[1]?.trim().split(/\s+/) ?? [];
                if (l.length === 2) { root.diskUsed = Number(l[0]); root.diskTotal = Number(l[1]); }
            }
        }
    }

    // Find the CPU temperature sensor once
    Process {
        running: true
        command: ["bash", "-c", "for d in /sys/class/hwmon/hwmon*; do case $(cat $d/name) in k10temp|coretemp|zenpower|cpu_thermal) echo $d/temp1_input; exit;; esac; done"]
        stdout: StdioCollector { onStreamFinished: root._tempPath = text.trim() }
    }

    // GPU: never wake a runtime-suspended dGPU just to read it
    Timer {
        interval: 5000
        running: root.gpuUsers > 0
        repeat: true
        triggeredOnStart: true
        onTriggered: { gpuProc.running = false; gpuProc.running = true; }
    }
    Process {
        id: gpuProc
        command: ["bash", "-c", "command -v nvidia-smi >/dev/null || { echo NONE; exit; }; st=$(cat /sys/bus/pci/drivers/nvidia/0000:*/power/runtime_status 2>/dev/null | head -1); [ \"$st\" = suspended ] && { echo SLEEP; exit; }; nvidia-smi --query-gpu=utilization.gpu,temperature.gpu,memory.used,memory.total,name --format=csv,noheader,nounits | head -1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const t = text.trim();
                if (t === "NONE" || t === "") { root.gpuAvailable = false; return; }
                root.gpuAvailable = true;
                if (t === "SLEEP") { root.gpuAsleep = true; root.gpuUtil = 0; return; }
                root.gpuAsleep = false;
                const p = t.split(",").map(s => s.trim());
                root.gpuUtil = Number(p[0]) / 100;
                root.gpuTemp = Number(p[1]);
                root.gpuMemUsed = Number(p[2]);
                root.gpuMemTotal = Number(p[3]) || 1;
                root.gpuName = (p[4] || "").replace(/NVIDIA GeForce /, "").replace(/ Laptop GPU/, "");
            }
        }
    }
}
