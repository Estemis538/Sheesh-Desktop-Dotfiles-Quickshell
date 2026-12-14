pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import qs.modules.common
import qs.modules.common.functions

/**
 * Recently played tracks (MPRIS players don't expose their queue — SoundCloud has
 * no TrackList — so the music tab shows what was played instead of what's next).
 * A track is recorded once it has been current for a few seconds.
 * Stored in ~/.local/state/quickshell/user/music_history.json (last 30).
 */
Singleton {
    id: root

    property var entries: [] // newest first: { title, artist, artUrl, player, time }
    readonly property MprisPlayer player: MprisController?.activePlayer ?? null
    readonly property string filePath: FileUtils.trimFileProtocol(`${Directories.state}/user/music_history.json`)

    function load() {} // referenced from shell.qml so recording starts with the shell

    // The last `n` tracks other than the one playing now
    function recent(n) {
        const cur = `${root.player?.trackTitle ?? ""}|${root.player?.trackArtist ?? ""}`;
        return root.entries.filter(e => `${e.title}|${e.artist}` !== cur).slice(0, n);
    }

    readonly property string trackId: `${player?.trackTitle ?? ""}|${player?.trackArtist ?? ""}`
    onTrackIdChanged: settleTimer.restart()
    Timer {
        id: settleTimer
        interval: 5000
        onTriggered: root.record()
    }

    function record() {
        const p = root.player;
        const title = p?.trackTitle ?? "";
        if (!p || title.length === 0) return;
        const artist = p.trackArtist ?? "";
        const rest = root.entries.filter(e => !(e.title === title && e.artist === artist));
        root.entries = [{ title, artist, artUrl: p.trackArtUrl ?? "", player: p.identity ?? "", time: Date.now() }, ...rest].slice(0, 30);
        file.setText(JSON.stringify(root.entries));
    }

    FileView {
        id: file
        path: root.filePath
        blockLoading: false
        onLoaded: {
            try { root.entries = JSON.parse(file.text()) ?? []; } catch (e) { root.entries = []; }
        }
    }
}
