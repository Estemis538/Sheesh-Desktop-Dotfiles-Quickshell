import QtQuick
import QtQuick.Layouts

// Month calendar grid (Monday first), today highlighted
ColumnLayout {
    id: root
    property date date: new Date()
    property color fg: "white"
    property color fgDim: Qt.rgba(1, 1, 1, 0.5)
    property color todayColor: "#ff453a"
    property real cell: 18
    property real fontSize: 10
    property string fontFamily: ""
    spacing: 2

    readonly property int year: date.getFullYear()
    readonly property int month: date.getMonth()
    readonly property int firstDow: (new Date(year, month, 1).getDay() + 6) % 7
    readonly property int days: new Date(year, month + 1, 0).getDate()

    Row {
        Repeater {
            model: ["П", "В", "С", "Ч", "П", "С", "В"]
            Text {
                required property string modelData
                required property int index
                width: root.cell
                horizontalAlignment: Text.AlignHCenter
                text: modelData
                color: index >= 5 ? root.fgDim : root.fgDim
                font.pixelSize: root.fontSize * 0.9
                font.weight: Font.DemiBold
                font.family: root.fontFamily
            }
        }
    }
    Grid {
        columns: 7
        Repeater {
            model: 42
            Item {
                required property int index
                readonly property int day: index - root.firstDow + 1
                readonly property bool inMonth: day >= 1 && day <= root.days
                readonly property bool today: inMonth && day === root.date.getDate()
                visible: index < Math.ceil((root.firstDow + root.days) / 7) * 7
                width: root.cell
                height: root.cell
                Rectangle {
                    anchors.centerIn: parent
                    width: root.cell * 0.92
                    height: width
                    radius: width / 2
                    color: root.todayColor
                    visible: parent.today
                }
                Text {
                    anchors.centerIn: parent
                    text: parent.inMonth ? parent.day : ""
                    color: parent.today ? "white" : ((parent.index % 7) >= 5 ? root.fgDim : root.fg)
                    font.pixelSize: root.fontSize
                    font.weight: parent.today ? Font.Bold : Font.Medium
                    font.family: root.fontFamily
                }
            }
        }
    }
}
