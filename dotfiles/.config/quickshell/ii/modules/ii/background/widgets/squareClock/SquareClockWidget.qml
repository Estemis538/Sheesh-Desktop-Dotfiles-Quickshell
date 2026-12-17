import QtQuick
import qs
import qs.services
import qs.modules.common
import qs.modules.ii.background.widgets

AbstractBackgroundWidget {
    id: root
    configEntryName: "squareClock"
    readonly property var cfg: Config.options.background.widgets.squareClock

    implicitWidth: face.implicitWidth
    implicitHeight: face.implicitHeight

    SquareClockFace {
        id: face
        anchors.fill: parent
        size: root.cfg.size
        theme: root.cfg.theme
        use24h: root.cfg.use24h
        secondsTicks: root.cfg.secondsTicks
        showDate: root.cfg.showDate
        radius: Math.min(root.cfg.borderRadius, root.cfg.size / 2)
    }
}
