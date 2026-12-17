import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Slider with the value shown next to it. `moved(v)` while dragging, `released(v)` at the end.
RowLayout {
    id: root
    property real from: 0
    property real to: 100
    property real stepSize: 1
    property real value: 0
    property string suffix: ""
    property int decimals: 0
    property real displayFactor: 1
    property int sliderWidth: 220
    signal moved(real v)
    signal released(real v)
    spacing: 12
    Text {
        Layout.preferredWidth: 46
        horizontalAlignment: Text.AlignRight
        text: (sl.value * root.displayFactor).toFixed(root.decimals) + root.suffix
        color: SysTheme.fgDim
        font.family: SysTheme.font
        font.pixelSize: 13
    }
    Slider {
        id: sl
        Layout.preferredWidth: root.sliderWidth
        from: root.from
        to: root.to
        stepSize: root.stepSize
        value: root.value
        onMoved: root.moved(value)
        onPressedChanged: if (!pressed) root.released(value)
        background: Rectangle {
            x: sl.leftPadding
            y: sl.topPadding + sl.availableHeight / 2 - height / 2
            width: sl.availableWidth
            height: 4
            radius: 2
            color: Qt.rgba(1, 1, 1, 0.14)
            Rectangle {
                width: sl.visualPosition * parent.width
                height: parent.height
                radius: 2
                color: SysTheme.accent
            }
        }
        handle: Rectangle {
            x: sl.leftPadding + sl.visualPosition * (sl.availableWidth - width)
            y: sl.topPadding + sl.availableHeight / 2 - height / 2
            width: sl.pressed ? 20 : 18
            height: width
            radius: width / 2
            color: "white"
            Behavior on width { NumberAnimation { duration: 90 } }
        }
    }
}
