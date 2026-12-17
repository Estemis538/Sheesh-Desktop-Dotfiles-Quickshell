pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.common
import qs.modules.common.functions

Singleton {
    id: root

    property list<var> visualizerPoints: []
    property bool active: false

    // Only run CAVA when there's an active player playing
    property int users: 0 // desktop widgets using the visualizer (refcount, independent of `active`)
    property bool shouldRun: (active || users > 0) && MprisController.isPlaying

    Process {
        id: cavaProc
        running: root.shouldRun
        onRunningChanged: {
            if (!cavaProc.running)
                root.visualizerPoints = [];
        }
        command: ["cava", "-p", `${FileUtils.trimFileProtocol(Directories.scriptPath)}/cava/raw_output_config.txt`]
        stdout: SplitParser {
            onRead: data => {
                const points = data.split(";").map(p => parseFloat(p.trim())).filter(p => !isNaN(p));
                root.visualizerPoints = points;
            }
        }
    }
}
