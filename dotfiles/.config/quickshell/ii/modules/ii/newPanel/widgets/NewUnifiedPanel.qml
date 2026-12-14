import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

Rectangle {
    id: root
    property real width: parent.width * 0.95
    property string status: "active"
    
    // Размеры панели (из настроек)
    property real customWidth: root.width
    property bool isPinnedLeft: false
    property bool isPinnedRight: false
    
    signal open()
    signal close()
    signal toggle()
    signal detachLeft()
    signal detachRight()
    signal pinLeft()
    signal pinRight()
    
    width: customWidth
    height: parent.height * 0.85
    color: Appearance.colors.colLayer1
    
    // Зона анимации для плавного появления
    clip: true
    anchors.top: parent.top
    anchors.left: isPinnedLeft ? undefined : parent.left
    anchors.right: isPinnedRight ? undefined : parent.right
    anchors.bottom: parent.bottom
    
    visible: status === "active"
    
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
    
    // Разделители для левой и правой сторон
    RowLayout {
        anchors.fill: parent
        anchors.margins: 8
        spacing: 6
        
        // ЛЕВАЯ ЧАСТЬ - Звёздочка
        LeftStarWidget {
            id: leftPart
            Layout.maximumWidth: leftSection.width
            Layout.preferredWidth: leftSection.width
        }
        
        // ЦЕНТРАЛЬНАЯ ЧАСТЬ - Музыка и система
        CenterWidgetGroup {
            id: centerPart
            Layout.fillWidth: true
            Layout.preferredWidth: centerSection.width
            Layout.maximumWidth: parent.width - 30
        }
        
        // ПРАВая ЧАСТЬ - Трей, время, батарея
        RightPanel {
            id: rightPart
            Layout.minimumWidth: rightSection.width
            Layout.preferredWidth: rightSection.width
            Layout.maximumWidth: parent.width - 15
        }
    }
    
    // Секции для расчёта ширины частей
    property real leftSectionWidth: centerSection.width * 0.25
    property real rightSectionWidth: centerSection.width * 0.30
    property real centerSectionWidth: parent.width - leftSectionWidth - rightSectionWidth
    
    Rectangle {
        id: leftSection
        anchors.left: parent.left
        anchors.right: leftPart
        anchors.margins: 6
        Layout.fillHeight: true
        visible: false // Скрыто по умолчанию, пока нет контента
        color: "transparent"
    }
    
    Rectangle {
        id: rightSection
        anchors.right: parent.right
        anchors.left: rightPart
        anchors.margins: 6
        Layout.fillHeight: true
        visible: false // Скрыто по умолчанию, пока нет контента
        color: "transparent"
    }
    
    Rectangle {
        id: centerSection
        anchors.left: leftPart
        anchors.right: rightPart
        anchors.margins: 6
        Layout.fillHeight: true
        visible: false // Скрыто по умолчанию, пока нет контента
        color: "transparent"
    }
    
    // Кнопки управления (скрываются)
    Rectangle {
        id: controlsOverlay
        anchors.fill: parent
        color: "transparent"
        
        // Кнопка свайпа влево (закрыть левую часть)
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
                        // Анимация свайпа для закрытия левой части
                        leftSection.width = 0
                        leftPart.opacity = 0
                        root.isPinnedLeft = true
                    }
                }
            }
        }
        
        // Кнопка свайпа вправо (закрыть правую часть)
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
                        // Анимация свайпа для закрытия правой части
                        rightSection.width = 0
                        rightPart.opacity = 0
                        root.isPinnedRight = true
                    }
                }
            }
        }
    }
    
    // Обработчики IPC (объединённые)
    IpcHandler {
        id: leftIpcHandler
        targets: [qs.ii]
        
        onTogglePressed: root.toggle()
        onOpenPressed: root.open()
        onClosePressed: root.close()
        onDetachPressed: root.detachLeft()
        onPinPressed: root.pinLeft()
    }
    
    IpcHandler {
        id: rightIpcHandler
        targets: [qs.ii]
        
        onTogglePressed: root.toggle()
        onOpenPressed: root.open()
        onClosePressed: root.close()
        onDetachPressed: root.detachRight()
        onPinPressed: root.pinRight()
    }
}
