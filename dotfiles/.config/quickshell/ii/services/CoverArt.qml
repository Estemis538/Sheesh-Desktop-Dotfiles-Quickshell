pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import qs.modules.common
import qs.modules.common.functions

/**
 * Shared cover-art cache for MPRIS players.
 * Uses the player's art URL; when a player sends none (SoundCloud Desktop does
 * that for some tracks) the cover is looked up by artist + title.
 *
 * Usage (binding):  source: CoverArt.forPlayer(player)   → "file://…" or ""
 */
Singleton {
    id: root

    property var ready: ({})     // key -> true once the file exists
    property var pending: ({})   // key -> true while fetching
    property var failed: ({})    // key -> true when nothing was found
    property int revision: 0

    function keyFor(url, artist, title) {
        return Qt.md5(url && url.length > 0 ? url : `search:${artist ?? ""}|${title ?? ""}`);
    }
    // Own folder: Directories.coverArt is wiped on every shell start, which raced with
    // downloads. Old files here are pruned by the fetch script (7 days).
    readonly property string dir: FileUtils.trimFileProtocol(`${Directories.cache}/media/covers`)
    function pathFor(key) {
        return `${root.dir}/${key}`;
    }

    // Local file URL for the player's current cover, or "" while loading / when none
    function forPlayer(player) {
        if (!player) return "";
        return forTrack(player.trackArtUrl ?? "", player.trackArtist ?? "", player.trackTitle ?? "");
    }
    // Same for a stored track (e.g. history entries)
    function forTrack(url, artist, title) {
        root.revision; // re-evaluate when a download finishes
        url = url ?? ""; artist = artist ?? ""; title = title ?? "";
        if (url.length === 0 && title.length === 0) return "";
        const key = keyFor(url, artist, title);
        if (root.ready[key]) return "file://" + pathFor(key);
        if (!root.pending[key] && !root.failed[key])
            Qt.callLater(root.fetch, key, url, artist, title);
        return "";
    }

    function fetch(key, url, artist, title) {
        if (root.ready[key] || root.pending[key] || root.failed[key]) return;
        root.pending[key] = true;
        const proc = fetcher.createObject(root, {
            key: key,
            command: [`${Directories.scriptPath}/media/fetch-cover.sh`, pathFor(key), url, artist, title]
        });
        proc.running = true;
    }

    Component {
        id: fetcher
        Process {
            id: proc
            property string key
            onExited: (exitCode) => {
                delete root.pending[proc.key];
                if (exitCode === 0) root.ready[proc.key] = true;
                else root.failed[proc.key] = true;
                root.revision++;
                proc.destroy();
            }
        }
    }
}
