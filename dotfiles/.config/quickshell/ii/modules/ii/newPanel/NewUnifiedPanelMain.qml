import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

Rectangle {
    id: root
    property real width: parent.width * 0.95
    
    // Размеры панели (из настроек)
    property real customWidth: root.width
    property bool isPinnedLeft: false
    property bool isPinnedRight: false
    
    signal open()
    signal close()
    signal toggle()
    
    width: customWidth
    height: parent.height * 0.85
    color: Appearance.colors.colLayer1
    
    // Градиентный фон панели
    QtGraphicalEffects.Shadow {
        target: root
        horizontalOffset: 0
        verticalOffset: -2
        radius: 15
        samples: 28
        transparentForeground: true
        foregroundColor: "transparent"
        shadowColor: "#000000"
        shadowOpacity: 0.15
    }
    
    // Разделители для левой и правой сторон (зона свайпа)
    Rectangle {
        anchors.left: parent.left
        width: 60
        height: parent.height
        color: "#3a2515"
        radius: 12
        
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (event.button === Qt.LeftButton) {
                    root.isPinnedLeft = true
                    leftSection.width = 0
                }
            }
        }
    }
    
    Rectangle {
        anchors.right: parent.right
        width: 60
        height: parent.height
        color: "#15253a"
        radius: 12
        
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (event.button === Qt.LeftButton) {
                    root.isPinnedRight = true
                    rightSection.width = 0
                }
            }
        }
    }
    
    // Секции панели
    property real leftSectionWidth: root.width * 0.35
    property real rightSectionWidth: root.width * 0.30
    
    Rectangle {
        id: leftSection
        anchors.left: parent.left
        anchors.right: leftContentArea
        anchors.margins: 6
        Layout.fillHeight: true
        visible: false
        color: "transparent"
    }
    
    Rectangle {
        id: rightSection
        anchors.right: parent.right
        anchors.left: rightContentArea
        anchors.margins: 6
        Layout.fillHeight: true
        visible: false
        color: "transparent"
    }
    
    Rectangle {
        id: leftContentArea
        anchors.left: leftSection
        anchors.right: centerContentArea
        anchors.margins: 6
        Layout.fillHeight: true
        visible: false
        color: "transparent"
    }
    
    Rectangle {
        id: centerContentArea
        anchors.left: leftContentArea
        anchors.right: rightSection
        anchors.margins: 6
        Layout.fillHeight: true
        visible: false
        color: "transparent"
    }
    
    Rectangle {
        id: rightContentArea
        anchors.right: parent.right
        anchors.left: rightSection
        anchors.margins: 6
        Layout.fillHeight: true
        visible: false
        color: "transparent"
    }
    
    // ЛЕВАЯ ЧАСТЬ - Звёздочка
    LeftStarWidget {
        id: leftPart
        anchors.left: parent.left
        anchors.right: centerContentArea
        anchors.margins: 6
        Layout.fillHeight: true
        visible: !isPinnedLeft && leftSection.width > 0
        
        onTogglePressed: root.toggle()
        onOpenPressed: root.open()
        onClosePressed: root.close()
        
        signal toggle()
        signal open()
        signal close()
    }
    
    // ЦЕНТРАЛЬНАЯ ЧАСТЬ - Музыка и уведомления
    MusicAndNotificationsWidget {
        id: centerPart
        anchors.left: leftContentArea
        anchors.right: rightSection
        anchors.margins: 6
        Layout.fillWidth: true
        Layout.fillHeight: true
        
        onTogglePressed: root.toggle()
        onOpenPressed: root.open()
        onClosePressed: root.close()
        
        signal toggle()
        signal open()
        signal close()
    }
    
    // ПРАВАЯ ЧАСТЬ - Трей, время, батарея
    RightPanel {
        id: rightPart
        anchors.right: parent.right
        anchors.left: centerContentArea
        anchors.margins: 6
        Layout.fillHeight: true
        visible: !isPinnedRight && rightSection.width > 0
        
        onTogglePressed: root.toggle()
        onOpenPressed: root.open()
        onClosePressed: root.close()
        
        signal toggle()
        signal open()
        signal close()
    }
    
    // Обработчики IPC (объединённые)
    IpcHandler {
        id: mainIpcHandler
        targets: [qs.ii]
        
        onTogglePressed: root.toggle()
        onOpenPressed: root.open()
        onClosePressed: root.close()
    }
}
