import QtQuick
import QtQuick.Layouts

MacCard {
    id: root
    padding: isSmall ? 15 : 16
    property date now: new Date()
    Timer { interval: 60000; running: root.visible; repeat: true; triggeredOnStart: true; onTriggered: root.now = new Date() }
    readonly property var monthsNom: ["Январь", "Февраль", "Март", "Апрель", "Май", "Июнь", "Июль", "Август", "Сентябрь", "Октябрь", "Ноябрь", "Декабрь"]
    readonly property var weekdays: ["воскресенье", "понедельник", "вторник", "среда", "четверг", "пятница", "суббота"]
    readonly property string weekday: weekdays[now.getDay()].toUpperCase()

    // small: today
    ColumnLayout {
        visible: root.size === "small"
        anchors.fill: parent
        spacing: 0
        Text { text: root.weekday; color: "#ff453a"; font.family: root.fontMain; font.pixelSize: 13; font.weight: Font.Bold }
        Text {
            text: root.now.getDate()
            color: root.fg
            font.family: root.fontNum
            font.pixelSize: 72
            font.weight: Font.Light
            Layout.topMargin: -8
        }
        Item { Layout.fillHeight: true }
        Text { text: root.monthsNom[root.now.getMonth()] + " " + root.now.getFullYear(); color: root.fgDim; font.family: root.fontMain; font.pixelSize: 12; font.weight: Font.DemiBold }
    }
    // medium: today + month
    RowLayout {
        visible: root.size === "medium"
        anchors.fill: parent
        spacing: 16
        ColumnLayout {
            Layout.preferredWidth: 120
            Layout.fillHeight: true
            spacing: 0
            Text { text: root.weekday; color: "#ff453a"; font.family: root.fontMain; font.pixelSize: 12; font.weight: Font.Bold }
            Text { text: root.now.getDate(); color: root.fg; font.family: root.fontNum; font.pixelSize: 64; font.weight: Font.Light; Layout.topMargin: -8 }
            Item { Layout.fillHeight: true }
            Text { text: root.monthsNom[root.now.getMonth()]; color: root.fgDim; font.family: root.fontMain; font.pixelSize: 12; font.weight: Font.DemiBold }
        }
        MonthGrid {
            Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
            date: root.now
            fg: root.fg
            fgDim: root.fgFaint
            cell: 24
            fontSize: 11
            fontFamily: root.fontMain
        }
    }
    // large: full month
    ColumnLayout {
        visible: root.isLarge
        anchors.fill: parent
        spacing: 10
        RowLayout {
            Text { text: root.monthsNom[root.now.getMonth()]; color: "#ff453a"; font.family: root.fontMain; font.pixelSize: 22; font.weight: Font.Bold }
            Text { text: root.now.getFullYear(); color: root.fgDim; font.family: root.fontMain; font.pixelSize: 22 }
        }
        MonthGrid {
            Layout.alignment: Qt.AlignHCenter
            date: root.now
            fg: root.fg
            fgDim: root.fgFaint
            cell: 46
            fontSize: 16
            fontFamily: root.fontMain
        }
        Item { Layout.fillHeight: true }
    }
}
