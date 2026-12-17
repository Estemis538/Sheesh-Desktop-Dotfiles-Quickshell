import QtQuick

// Loads the face for a widget type: "cpu" -> CpuFace.qml
Item {
    id: root
    property string type: ""
    property string size: "small"
    property var opts: ({})
    property string instId: ""
    implicitWidth: loader.item ? loader.item.implicitWidth : 170
    implicitHeight: loader.item ? loader.item.implicitHeight : 170
    Loader {
        id: loader
        anchors.fill: parent
        source: root.type === "" ? "" : Qt.resolvedUrl(root.type.charAt(0).toUpperCase() + root.type.slice(1) + "Face.qml")
    }
    Binding { target: loader.item; property: "size"; value: root.size; when: loader.item !== null }
    Binding { target: loader.item; property: "opts"; value: root.opts; when: loader.item !== null }
    Binding { target: loader.item; property: "instId"; value: root.instId; when: loader.item !== null }
}
