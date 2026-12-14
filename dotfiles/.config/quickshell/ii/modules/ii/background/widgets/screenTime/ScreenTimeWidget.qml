import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.ii.background.widgets

AbstractBackgroundWidget {
    id: root

    configEntryName: "screenTime"

    readonly property var cfg: Config.options.background.widgets.screenTime

    implicitWidth: cfg.widgetWidth || 340
    implicitHeight: cfg.widgetHeight || 440

    // 0 = today, 1 = week
    property int mode: 0

    // Snapshot the data every 30 s instead of binding to every 5 s tick:
    // each change repaints the whole desktop layer, so fewer updates = less CPU.
    property string todayKey: ""
    property int todayTotal: 0
    property int yesterdayTotal: 0
    property var week: []
    property var hours: []
    property var apps: []
    readonly property int weekTotal: week.reduce((a, d) => a + d.seconds, 0)
    readonly property int activeDays: Math.max(1, week.filter(d => d.seconds > 0).length)

    function refresh() {
        const st = ScreenTime;
        root.todayKey = st.daysAgoKey(0);
        root.todayTotal = st.dayTotal(root.todayKey);
        root.yesterdayTotal = st.dayTotal(st.daysAgoKey(1));
        root.week = st.lastDays(7);
        root.hours = st.hoursOf(root.todayKey);
        root.apps = st.topApps(root.mode === 0 ? 1 : 7, root.cfg.topCount || 6);
    }
    Timer {
        interval: 30000
        running: root.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
    onModeChanged: refresh()
    Connections {
        target: ScreenTime
        function onLoadedChanged() { root.refresh() }
    }
    Connections {
        target: root.cfg
        function onTopCountChanged() { root.refresh() }
    }

    readonly property int shownTotal: mode === 0 ? todayTotal : weekTotal
    readonly property string subtitle: {
        if (mode === 1)
            return `в среднем ${ScreenTime.formatDuration(weekTotal / activeDays)} в день`;
        if (yesterdayTotal <= 0)
            return "сегодня";
        const diff = Math.round((todayTotal - yesterdayTotal) / yesterdayTotal * 100);
        return `вчера ${ScreenTime.formatDuration(yesterdayTotal)} · ${diff >= 0 ? "+" : ""}${diff}%`;
    }

    function appName(id) {
        const entry = DesktopEntries.heuristicLookup(id);
        if (entry?.name) return entry.name;
        const s = id.split(".").pop().replace(/[-_]/g, " ");
        return s.charAt(0).toUpperCase() + s.slice(1);
    }

    StyledDropShadow {
        target: card
    }

    Rectangle {
        id: card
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

            // ── Header ──
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                MaterialSymbol {
                    text: "hourglass_top"
                    iconSize: 22
                    color: Appearance.colors.colPrimary
                }
                StyledText {
                    Layout.fillWidth: true
                    text: "Экранное время"
                    font.pixelSize: 15
                    font.weight: Font.Bold
                    color: Appearance.colors.colOnLayer0
                    elide: Text.ElideRight
                }
                // Segmented: Сегодня / Неделя
                Rectangle {
                    implicitWidth: segRow.implicitWidth + 6
                    implicitHeight: 28
                    radius: 14
                    color: ColorUtils.transparentize(Appearance.colors.colOnLayer0, 0.93)
                    Row {
                        id: segRow
                        anchors.centerIn: parent
                        spacing: 2
                        Repeater {
                            model: ["Сегодня", "Неделя"]
                            Rectangle {
                                id: seg
                                required property string modelData
                                required property int index
                                readonly property bool active: root.mode === index
                                width: segText.implicitWidth + 16
                                height: 22
                                radius: 11
                                color: active ? Appearance.colors.colPrimary : (segMouse.containsMouse ? Appearance.colors.colLayer1Hover : "transparent")
                                Behavior on color { ColorAnimation { duration: 150 } }
                                StyledText {
                                    id: segText
                                    anchors.centerIn: parent
                                    text: seg.modelData
                                    font.pixelSize: 11
                                    font.weight: Font.DemiBold
                                    color: seg.active ? Appearance.colors.colOnPrimary : Appearance.colors.colSubtext
                                }
                                MouseArea {
                                    id: segMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.mode = seg.index
                                }
                            }
                        }
                    }
                }
            }

            // ── Total ──
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                StyledText {
                    text: ScreenTime.formatDuration(root.shownTotal)
                    font.pixelSize: 30
                    font.family: Appearance.font.family.expressive
                    font.weight: Font.Medium
                    color: Appearance.colors.colOnLayer0
                }
                RowLayout {
                    spacing: 6
                    StyledText {
                        text: root.subtitle
                        font.pixelSize: 12
                        color: Appearance.colors.colSubtext
                    }
                    Rectangle {
                        visible: ScreenTime.counting
                        implicitWidth: 6
                        implicitHeight: 6
                        radius: 3
                        // Static dot: an infinite pulse here made the whole desktop layer
                        // (4K wallpaper + depth effect) redraw at 60 fps → ~30% CPU
                        color: Appearance.colors.colPrimary
                    }
                    StyledText {
                        visible: ScreenTime.counting
                        Layout.fillWidth: true
                        text: root.appName(ScreenTime.currentApp)
                        font.pixelSize: 12
                        color: Appearance.colors.colSubtext
                        elide: Text.ElideRight
                    }
                }
            }

            // ── Chart ──
            Item {
                id: chart
                Layout.fillWidth: true
                implicitHeight: 92
                readonly property var values: root.mode === 0 ? root.hours : root.week.map(d => d.seconds)
                readonly property var labels: root.mode === 0 ? ["0", "", "", "", "", "", "6", "", "", "", "", "", "12", "", "", "", "", "", "18", "", "", "", "", ""] : root.week.map(d => d.label)
                readonly property real maxValue: Math.max(1, ...values)
                readonly property int highlight: { root.hours; return root.mode === 0 ? new Date().getHours() : values.length - 1; }

                Row {
                    id: bars
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.bottom: labelRow.top
                    anchors.bottomMargin: 4
                    spacing: root.mode === 0 ? 3 : 8
                    readonly property real barWidth: (width - spacing * (chart.values.length - 1)) / chart.values.length

                    Repeater {
                        model: chart.values.length
                        Item {
                            id: barItem
                            required property int index
                            readonly property real value: chart.values[index] ?? 0
                            width: bars.barWidth
                            height: bars.height
                            Rectangle {
                                anchors.fill: parent
                                radius: Math.min(4, width / 2)
                                color: ColorUtils.transparentize(Appearance.colors.colOnLayer0, 0.95)
                            }
                            Rectangle {
                                anchors.bottom: parent.bottom
                                width: parent.width
                                height: Math.max(barItem.value > 0 ? 3 : 0, parent.height * barItem.value / chart.maxValue)
                                radius: Math.min(4, width / 2)
                                color: barItem.index === chart.highlight ? Appearance.colors.colPrimary : ColorUtils.transparentize(Appearance.colors.colPrimary, 0.5)
                                Behavior on height { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                            }
                            MouseArea {
                                id: barMouse
                                anchors.fill: parent
                                hoverEnabled: true
                            }
                            StyledToolTip {
                                extraVisibleCondition: barMouse.containsMouse
                                text: (root.mode === 0 ? `${barItem.index}:00 — ` : `${root.week[barItem.index]?.label ?? ""} — `) + ScreenTime.formatDuration(barItem.value)
                            }
                        }
                    }
                }
                Row {
                    id: labelRow
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    spacing: bars.spacing
                    Repeater {
                        model: chart.labels.length
                        StyledText {
                            required property int index
                            width: bars.barWidth
                            horizontalAlignment: root.mode === 0 ? Text.AlignLeft : Text.AlignHCenter
                            text: chart.labels[index]
                            font.pixelSize: 10
                            color: Appearance.colors.colSubtext
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: Appearance.colors.colOutlineVariant
                opacity: 0.5
            }

            // ── Top apps ──
            ListView {
                id: appList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 6
                interactive: contentHeight > height
                boundsBehavior: Flickable.StopAtBounds
                model: root.apps
                readonly property real maxSeconds: Math.max(1, root.apps[0]?.seconds ?? 1)

                delegate: RowLayout {
                    id: appRow
                    required property var modelData
                    width: appList.width
                    spacing: 10

                    IconImage {
                        implicitSize: 26
                        source: Quickshell.iconPath(AppSearch.guessIcon(appRow.modelData.app), "application-x-executable")
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3
                        RowLayout {
                            Layout.fillWidth: true
                            StyledText {
                                Layout.fillWidth: true
                                text: root.appName(appRow.modelData.app)
                                font.pixelSize: 13
                                color: Appearance.colors.colOnLayer0
                                elide: Text.ElideRight
                            }
                            StyledText {
                                text: ScreenTime.formatDuration(appRow.modelData.seconds)
                                font.pixelSize: 12
                                color: Appearance.colors.colSubtext
                            }
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 4
                            radius: 2
                            color: ColorUtils.transparentize(Appearance.colors.colOnLayer0, 0.92)
                            Rectangle {
                                height: parent.height
                                radius: parent.radius
                                width: parent.width * appRow.modelData.seconds / appList.maxSeconds
                                color: Appearance.colors.colPrimary
                                Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                            }
                        }
                    }
                }

                StyledText {
                    anchors.centerIn: parent
                    visible: root.apps.length === 0
                    text: "Пока нет данных —\nвремя начнёт считаться сразу"
                    horizontalAlignment: Text.AlignHCenter
                    font.pixelSize: 12
                    color: Appearance.colors.colSubtext
                }
            }
        }
    }
}
