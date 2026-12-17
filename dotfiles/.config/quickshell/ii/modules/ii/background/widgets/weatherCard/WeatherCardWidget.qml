import QtQuick
import qs
import qs.services
import qs.modules.common
import qs.modules.ii.background.widgets

AbstractBackgroundWidget {
    id: root
    configEntryName: "weatherCard"
    readonly property var cfg: Config.options.background.widgets.weatherCard

    implicitWidth: face.implicitWidth
    implicitHeight: face.implicitHeight

    WeatherCardFace {
        id: face
        anchors.fill: parent
        size: root.cfg.size
        theme: root.cfg.theme
        cityLabel: root.cfg.cityLabel
        hours: root.cfg.hours
        radius: root.cfg.borderRadius
        opacity: root.cfg.opacity
    }
}
