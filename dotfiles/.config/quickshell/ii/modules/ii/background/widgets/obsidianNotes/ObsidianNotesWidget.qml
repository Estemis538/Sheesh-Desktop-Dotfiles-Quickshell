import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.common.widgets.widgetCanvas
import qs.modules.ii.background.widgets

AbstractBackgroundWidget {
    id: root

    configEntryName: "obsidianNotes"

    readonly property var cfg: Config.options.background.widgets.obsidianNotes

    implicitWidth: cfg.widgetWidth || 340
    implicitHeight: cfg.widgetHeight || 420

    // ── Paths ─────────────────────────────────────────────────────
    // Tolerates a note path pasted into the vault field and absolute note paths
    readonly property string vaultPath: {
        let v = (cfg.vaultPath || "").trim().replace(/\/+$/, "");
        if (v.toLowerCase().endsWith(".md"))
            v = v.substring(0, v.lastIndexOf("/"));
        return v;
    }
    readonly property string fullFilePath: {
        const n = (cfg.defaultNote || "").trim();
        if (n.startsWith("/"))
            return n;
        return root.vaultPath + "/" + n;
    }
    readonly property string vaultName: vaultPath.substring(vaultPath.lastIndexOf("/") + 1)
    readonly property string noteRelToVault: fullFilePath.startsWith(vaultPath + "/") ? fullFilePath.substring(vaultPath.length + 1) : fullFilePath
    readonly property string noteTitle: {
        const name = fullFilePath.substring(fullFilePath.lastIndexOf("/") + 1);
        return name.replace(/(\.md)+$/i, "") || "Заметка";
    }

    property var linesList: []
    property var items: []         // parsed note: {kind, text, lineIndex, completed, level}
    property bool noteMissing: false
    readonly property int taskCount: items.filter(i => i.kind === "task").length
    readonly property int doneCount: items.filter(i => i.kind === "task" && i.completed).length

    // ── Note file (auto-reloads when edited in Obsidian) ──────────
    FileView {
        id: noteFile
        path: root.fullFilePath
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            root.noteMissing = false;
            root.parse(noteFile.text());
        }
        onLoadFailed: {
            root.noteMissing = true;
            root.items = [];
            root.linesList = [];
        }
    }

    function parse(text) {
        const lines = text.split("\n");
        root.linesList = lines;
        const out = [];
        let i = 0;
        // skip YAML frontmatter
        if (lines[0]?.trim() === "---") {
            i = 1;
            while (i < lines.length && lines[i].trim() !== "---") i++;
            i++;
        }
        let lastBlank = true;
        for (; i < lines.length; i++) {
            const line = lines[i];
            let m;
            if ((m = line.match(/^\s*[-*+]\s*\[\s\]\s*(.*)/))) {
                out.push({ kind: "task", text: m[1].trim(), lineIndex: i, completed: false, level: 0 });
            } else if ((m = line.match(/^\s*[-*+]\s*\[[xX]\]\s*(.*)/))) {
                out.push({ kind: "task", text: m[1].trim(), lineIndex: i, completed: true, level: 0 });
            } else if ((m = line.match(/^(#{1,6})\s+(.*)/))) {
                out.push({ kind: "heading", text: m[2].trim(), lineIndex: i, completed: false, level: m[1].length });
            } else if ((m = line.match(/^(\s*)[-*+]\s+(.*)/))) {
                out.push({ kind: "bullet", text: m[2].trim(), lineIndex: i, completed: false, level: Math.floor(m[1].length / 2) });
            } else if (line.trim() === "") {
                if (!lastBlank && out.length > 0)
                    out.push({ kind: "space", text: "", lineIndex: i, completed: false, level: 0 });
                lastBlank = true;
                continue;
            } else {
                out.push({ kind: "text", text: line.trim(), lineIndex: i, completed: false, level: 0 });
            }
            lastBlank = false;
        }
        root.items = out;
    }

    // Obsidian-flavoured inline markdown → what StyledText understands
    function inline(t) {
        return t.replace(/\[\[([^\]|]+)\|([^\]]+)\]\]/g, "$2").replace(/\[\[([^\]]+)\]\]/g, "$1").replace(/==([^=]+)==/g, "**$1**");
    }

    function toggleTaskInFile(lineIdx, done) {
        if (lineIdx < 0 || lineIdx >= root.linesList.length)
            return;
        const lines = root.linesList.slice();
        lines[lineIdx] = done ? lines[lineIdx].replace(/\[\s\]/, "[x]") : lines[lineIdx].replace(/\[[xX]\]/, "[ ]");
        root.linesList = lines;
        root.items = root.items.map(it => it.lineIndex === lineIdx ? Object.assign({}, it, { completed: done }) : it);
        noteFile.setText(lines.join("\n"));
    }

    // ── Note list for the quick switcher ──────────────────────────
    property var notes: []
    property bool pickerOpen: false
    Process {
        id: notesProc
        command: ["bash", "-c", 'cd "$1" 2>/dev/null && find . -name "*.md" -not -path "./.obsidian/*" -not -path "./.trash/*" -printf "%T@ %P\\n" | sort -rn | cut -d" " -f2-', "_", root.vaultPath]
        stdout: StdioCollector {
            onStreamFinished: root.notes = this.text.split("\n").filter(s => s.length > 0)
        }
    }
    onPickerOpenChanged: if (pickerOpen) {
        notesProc.running = false;
        notesProc.running = true;
    }

    // ── UI ────────────────────────────────────────────────────────
    StyledDropShadow {
        target: backgroundCard
    }

    Rectangle {
        id: backgroundCard
        anchors.fill: parent
        radius: root.cfg.borderRadius ?? 16
        color: ColorUtils.applyAlpha(Appearance.colors.colLayer0, root.cfg.opacity || 0.85)
        border.color: ColorUtils.transparentize(Appearance.colors.colOnLayer0, 0.92)
        border.width: 1
        clip: true

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 10

            // Header: title (click → choose another note) · refresh · open in Obsidian
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 32
                    radius: 8
                    color: titleMouse.containsMouse || root.pickerOpen ? Appearance.colors.colLayer1Hover : "transparent"

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 4
                        anchors.rightMargin: 6
                        spacing: 8
                        MaterialSymbol {
                            text: "edit_note"
                            iconSize: 22
                            color: Appearance.colors.colPrimary
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: root.noteTitle
                            font.pixelSize: 15
                            font.weight: Font.Bold
                            color: Appearance.colors.colOnLayer0
                            elide: Text.ElideRight
                        }
                        StyledText {
                            visible: root.taskCount > 0 && !root.pickerOpen
                            text: `${root.doneCount}/${root.taskCount}`
                            font.pixelSize: 12
                            color: Appearance.colors.colSubtext
                        }
                        MaterialSymbol {
                            text: root.pickerOpen ? "expand_less" : "expand_more"
                            iconSize: 18
                            color: Appearance.colors.colSubtext
                        }
                    }
                    MouseArea {
                        id: titleMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.pickerOpen = !root.pickerOpen
                    }
                }

                ObsidianHeaderButton {
                    icon: "refresh"
                    onClicked: noteFile.reload()
                }
                ObsidianHeaderButton {
                    icon: "open_in_new"
                    iconColor: Appearance.colors.colPrimary
                    onClicked: Quickshell.execDetached(["xdg-open", "obsidian://open?vault=" + encodeURIComponent(root.vaultName) + "&file=" + encodeURIComponent(root.noteRelToVault.replace(/\.md$/i, ""))])
                }
            }

            // Progress bar for tasks
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 3
                radius: 2
                visible: root.taskCount > 0 && !root.pickerOpen
                color: ColorUtils.transparentize(Appearance.colors.colOnLayer0, 0.9)
                Rectangle {
                    height: parent.height
                    radius: parent.radius
                    width: parent.width * (root.taskCount > 0 ? root.doneCount / root.taskCount : 0)
                    color: Appearance.colors.colPrimary
                    Behavior on width { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
                }
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                visible: !(root.taskCount > 0 && !root.pickerOpen)
                color: Appearance.colors.colOutlineVariant
                opacity: 0.5
            }

            // ── Note content ──
            ListView {
                id: contentList
                visible: !root.pickerOpen
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 2
                model: root.items
                boundsBehavior: Flickable.StopAtBounds

                delegate: Loader {
                    id: rowLoader
                    required property var modelData
                    width: contentList.width
                    sourceComponent: modelData.kind === "task" ? taskRow : modelData.kind === "heading" ? headingRow : modelData.kind === "space" ? spaceRow : textRow

                    Component {
                        id: taskRow
                        ObsidianTaskItem {
                            width: contentList.width
                            taskText: root.inline(rowLoader.modelData.text).replace(/\*\*|__|`/g, "")
                            isCompleted: rowLoader.modelData.completed
                            lineIndex: rowLoader.modelData.lineIndex
                            onTaskToggled: (idx, done) => root.toggleTaskInFile(idx, done)
                        }
                    }
                    Component {
                        id: headingRow
                        StyledText {
                            width: contentList.width
                            topPadding: 6
                            bottomPadding: 2
                            leftPadding: 4
                            text: root.inline(rowLoader.modelData.text)
                            textFormat: Text.MarkdownText
                            wrapMode: Text.Wrap
                            font.pixelSize: Math.max(13, 19 - rowLoader.modelData.level * 2)
                            font.weight: Font.Bold
                            color: Appearance.colors.colPrimary
                        }
                    }
                    Component {
                        id: textRow
                        RowLayout {
                            width: contentList.width
                            spacing: 6
                            Item {
                                visible: rowLoader.modelData.kind === "bullet"
                                implicitWidth: 10 + rowLoader.modelData.level * 12
                                implicitHeight: 16
                                Rectangle {
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 5
                                    height: 5
                                    radius: 3
                                    color: Appearance.colors.colPrimary
                                    opacity: 0.8
                                }
                            }
                            StyledText {
                                Layout.fillWidth: true
                                leftPadding: rowLoader.modelData.kind === "bullet" ? 2 : 4
                                text: root.inline(rowLoader.modelData.text)
                                textFormat: Text.MarkdownText
                                wrapMode: Text.Wrap
                                font.pixelSize: 13
                                color: Appearance.colors.colOnLayer0
                            }
                        }
                    }
                    Component {
                        id: spaceRow
                        Item { width: contentList.width; height: 6 }
                    }
                }

                // Empty / missing states
                ColumnLayout {
                    anchors.centerIn: parent
                    width: parent.width - 20
                    visible: root.items.length === 0
                    spacing: 8
                    MaterialSymbol {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.noteMissing ? "search_off" : "auto_awesome"
                        iconSize: 32
                        color: Appearance.colors.colSubtext
                    }
                    StyledText {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        text: root.noteMissing ? "Заметка не найдена.\nНажми на название сверху и выбери заметку из списка." : "Заметка пустая ✨"
                        color: Appearance.colors.colSubtext
                        font.pixelSize: 13
                    }
                }
            }

            // ── Quick note switcher ──
            ListView {
                id: pickerList
                visible: root.pickerOpen
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 2
                model: root.notes
                boundsBehavior: Flickable.StopAtBounds

                delegate: Rectangle {
                    id: noteRow
                    required property string modelData
                    readonly property bool current: root.fullFilePath === root.vaultPath + "/" + modelData
                    width: pickerList.width
                    height: 40
                    radius: 8
                    color: current ? ColorUtils.transparentize(Appearance.colors.colPrimary, 0.82) : rowMouse.containsMouse ? Appearance.colors.colLayer1Hover : "transparent"

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        spacing: 8
                        MaterialSymbol {
                            text: noteRow.current ? "check_circle" : "description"
                            iconSize: 18
                            color: noteRow.current ? Appearance.colors.colPrimary : Appearance.colors.colSubtext
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            StyledText {
                                Layout.fillWidth: true
                                text: noteRow.modelData.substring(noteRow.modelData.lastIndexOf("/") + 1).replace(/(\.md)+$/i, "")
                                font.pixelSize: 13
                                color: Appearance.colors.colOnLayer0
                                elide: Text.ElideRight
                            }
                            StyledText {
                                Layout.fillWidth: true
                                visible: noteRow.modelData.includes("/")
                                text: noteRow.modelData.substring(0, noteRow.modelData.lastIndexOf("/"))
                                font.pixelSize: 10
                                color: Appearance.colors.colSubtext
                                elide: Text.ElideMiddle
                            }
                        }
                    }
                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Config.options.background.widgets.obsidianNotes.vaultPath = root.vaultPath;
                            Config.options.background.widgets.obsidianNotes.defaultNote = noteRow.modelData;
                            root.pickerOpen = false;
                        }
                    }
                }

                StyledText {
                    anchors.centerIn: parent
                    visible: root.notes.length === 0
                    text: "В папке Vault нет заметок"
                    color: Appearance.colors.colSubtext
                    font.pixelSize: 13
                }
            }
        }
    }
}
