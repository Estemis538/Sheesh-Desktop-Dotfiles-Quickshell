import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.ii.background.widgets
import qs.modules.ii.background.widgets.hub

/**
 * Desktop Hub: a permanent, wide desktop widget bundling quick app
 * launching, workspace presets, notes, tasks, now playing and recent
 * notifications into one panel.
 *
 * Laid out as an asymmetric "bento" grid rather than one column of
 * same-width blocks: Quick Apps and Notifications are long strips at the
 * top/bottom, Presets is a tall hero tile, Now Playing is a wide tile next
 * to it, and Notes/Tasks are small square tiles. Every tile is independently
 * toggleable through the Widget Manager
 * (Config.options.background.widgets.desktopHub.sections.*).
 */
AbstractBackgroundWidget {
    id: root

    configEntryName: "desktopHub"

    readonly property var cfg: Config.options.background.widgets.desktopHub
    readonly property var sections: root.cfg.sections
    // Row heights for the fixed bento shapes (px)
    readonly property real stripHeight: 116
    readonly property real midRowHeight: 104

    // One accent color per tile, derived from the active theme (not hardcoded
    // hex) so the bento grid reads as distinct sections instead of one flat
    // gray panel, while still following whatever theme/wallpaper is active.
    readonly property color accentQuickApps: Appearance.colors.colPrimary
    readonly property color accentPresets: Appearance.colors.colTertiary
    readonly property color accentMusic: Appearance.colors.colSecondary
    readonly property color accentNotes: ColorUtils.mix(Appearance.colors.colSecondary, Appearance.colors.colTertiary, 0.5)
    readonly property color accentTasks: ColorUtils.mix(Appearance.colors.colPrimary, Appearance.colors.colSecondary, 0.5)
    readonly property color accentNotifications: ColorUtils.mix(Appearance.colors.colPrimary, Appearance.colors.colTertiary, 0.5)

    // Width is a % of the screen (not a fixed px value) so the widget stays
    // proportionally wide regardless of monitor resolution.
    implicitWidth: root.screenWidth * (root.cfg.widgetWidthPercent / 100)
    implicitHeight: root.cfg.widgetHeight

    cursorShape: Qt.ArrowCursor

    StyledDropShadow {
        target: backgroundShape
    }

    Rectangle {
        id: backgroundShape
        anchors.fill: parent
        radius: root.cfg.borderRadius
        color: ColorUtils.applyAlpha(Appearance.colors.colLayer0, root.cfg.opacity)
        border.color: ColorUtils.transparentize(Appearance.colors.colOnLayer0, 0.92)
        border.width: 1
        clip: true
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        GridLayout {
            id: bentoGrid
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: 3
            rowSpacing: 12
            columnSpacing: 12

            // ── Long strip: Quick Apps ──────────────────────────────
            Loader {
                Layout.row: 0
                Layout.column: 0
                Layout.columnSpan: 3
                Layout.fillWidth: true
                Layout.preferredHeight: active ? root.stripHeight : 0
                active: root.sections.quickApps
                visible: active
                sourceComponent: HubTile {
                    icon: "bolt"
                    label: Translation.tr("Quick Apps")
                    accentColor: root.accentQuickApps
                    QuickAppsSection {}
                }
            }

            // ── Hero tile: Workspace Presets (spans two rows) ───────
            Loader {
                Layout.row: 1
                Layout.rowSpan: 2
                Layout.column: 0
                Layout.fillWidth: true
                Layout.fillHeight: active
                Layout.preferredHeight: active ? (root.midRowHeight * 2 + bentoGrid.rowSpacing) : 0
                active: root.sections.presets
                visible: active
                sourceComponent: HubTile {
                    icon: "bookmark"
                    label: Translation.tr("Workspace Presets")
                    accentColor: root.accentPresets
                    PresetsSection {}
                }
            }

            // ── Wide tile: Now Playing ───────────────────────────────
            Loader {
                Layout.row: 1
                Layout.column: 1
                Layout.columnSpan: 2
                Layout.fillWidth: true
                Layout.preferredHeight: active ? root.midRowHeight : 0
                active: root.sections.music && (!root.cfg.music.hideWhenIdle || MprisController.activePlayer != null)
                visible: active
                sourceComponent: HubTile {
                    icon: "music_note"
                    label: Translation.tr("Now Playing")
                    accentColor: root.accentMusic
                    NowPlayingSection {
                        showAlbumCover: root.cfg.music.showAlbumCover
                        preferredPlayer: root.cfg.music.preferredPlayer
                    }
                }
            }

            // ── Square tile: Notes ───────────────────────────────────
            Loader {
                Layout.row: 2
                Layout.column: 1
                Layout.fillWidth: true
                Layout.preferredHeight: active ? root.midRowHeight : 0
                active: root.sections.notes
                visible: active
                sourceComponent: HubTile {
                    icon: "sticky_note_2"
                    label: Translation.tr("Notes")
                    accentColor: root.accentNotes
                    NotesSection {}
                }
            }

            // ── Square tile: Tasks ───────────────────────────────────
            Loader {
                Layout.row: 2
                Layout.column: 2
                Layout.fillWidth: true
                Layout.preferredHeight: active ? root.midRowHeight : 0
                active: root.sections.tasks
                visible: active
                sourceComponent: HubTile {
                    icon: "checklist"
                    label: Translation.tr("Tasks")
                    accentColor: root.accentTasks
                    TasksSection {
                        maxCount: root.cfg.tasks.count
                    }
                }
            }

            // ── Long strip: Notifications ─────────────────────────────
            Loader {
                Layout.row: 3
                Layout.column: 0
                Layout.columnSpan: 3
                Layout.fillWidth: true
                Layout.preferredHeight: active ? root.stripHeight : 0
                active: root.sections.notifications
                visible: active
                sourceComponent: HubTile {
                    icon: "notifications"
                    label: Translation.tr("Notifications")
                    accentColor: root.accentNotifications
                    NotificationsSection {
                        maxCount: root.cfg.notifications.count
                    }
                }
            }
        }
    }
}
