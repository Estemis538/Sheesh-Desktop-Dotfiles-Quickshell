pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import qs.modules.common
import qs.modules.common.functions

/**
 * Time-synced lyrics for the current track (LRCLIB, free, no key).
 * Call Lyrics.ensure(player) when lyrics are needed (e.g. the music tab is shown);
 * results are cached in memory and on disk (~/.cache/quickshell/lyrics).
 *
 *   Lyrics.lines   [{ t: seconds, text }]   (synced; empty if only plain text)
 *   Lyrics.plain   plain text fallback
 *   Lyrics.status  "idle" | "loading" | "found" | "none"
 */
Singleton {
    id: root

    property string currentKey: ""
    property var lines: []
    property string plain: ""
    property string status: "idle"
    readonly property bool hasSynced: lines.length > 0

    readonly property string cacheDir: FileUtils.trimFileProtocol(`${Directories.cache}/lyrics`)
    property var memory: ({}) // key -> { lines, plain, none }

    function keyFor(artist, title) {
        return Qt.md5(`${artist ?? ""}|${title ?? ""}`);
    }

    function ensure(player) {
        if (!player) return;
        const artist = player.trackArtist ?? "";
        const title = player.trackTitle ?? "";
        if (title.length === 0) {
            root.currentKey = "";
            root.apply({ none: true });
            return;
        }
        const key = keyFor(artist, title);
        if (key === root.currentKey && root.status !== "idle") return;
        root.currentKey = key;
        if (root.memory[key]) {
            root.apply(root.memory[key]);
            return;
        }
        root.lines = [];
        root.plain = "";
        root.status = "loading";
        fetcher.key = key;
        fetcher.command = ["bash", "-c",
            'f="$1"; if [ -s "$f" ]; then cat "$f"; exit; fi; ' +
            'r=$(python3 -I "$2" "$3" "$4" "$5"); printf "%s" "$r"; ' +
            'case "$r" in *\\"none\\"*|"") ;; *) mkdir -p "$(dirname "$f")"; printf "%s" "$r" > "$f";; esac',
            "_", `${root.cacheDir}/${key}.json`, `${Directories.scriptPath}/media/fetch-lyrics.py`,
            artist, title, String(Math.round(player.length ?? 0))];
        fetcher.running = false;
        fetcher.running = true;
    }

    function apply(entry) {
        root.lines = entry.lines ?? [];
        root.plain = entry.plain ?? "";
        root.status = (entry.none || (root.lines.length === 0 && root.plain.length === 0)) ? "none" : "found";
    }

    // Index of the line being sung at `position` seconds (-1 before the first line)
    function indexAt(position) {
        const l = root.lines;
        let lo = 0, hi = l.length - 1, ans = -1;
        while (lo <= hi) {
            const mid = (lo + hi) >> 1;
            if (l[mid].t <= position + 0.15) { ans = mid; lo = mid + 1; } else hi = mid - 1;
        }
        return ans;
    }

    Process {
        id: fetcher
        property string key
        stdout: StdioCollector {
            onStreamFinished: {
                let entry = { none: true };
                try {
                    const d = JSON.parse(this.text);
                    if (!d.none)
                        entry = {
                            lines: (d.synced ?? []).map(x => ({ t: x[0], text: x[1] })),
                            plain: d.plain ?? ""
                        };
                } catch (e) {}
                root.memory[fetcher.key] = entry;
                if (fetcher.key === root.currentKey) root.apply(entry);
            }
        }
    }
}
