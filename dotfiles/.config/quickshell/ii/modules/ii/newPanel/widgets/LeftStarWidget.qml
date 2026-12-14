import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls

Rectangle {
    id: root
    property real width: parent.width * 0.98
    
    // Состояние звёздочки: active / detached
    property string starState: "active"
    
    // Музыкальный плеер (в левой части)
    Music {
        id: musicPlayerLeft
        anchors.fill: parent
        anchors.margins: 12
        visible: !MusicWidgetGroup.visible && !FavoritesWidget.visible
        
        // Горячие клавиши для левого модуля
        onTogglePressed: root.toggle()
        onOpenPressed: root.open()
        onClosePressed: root.close()
        
        signal toggle()
        signal open()
        signal close()
    }
    
    // Звёздочка (Favorites)
    FavoritesWidget {
        id: favoritesWidget
        anchors.fill: parent
        anchors.margins: 12
        visible: starState === "active" && !MusicWidgetGroup.visible
        
        // Горячие клавиши для левого модуля
        onTogglePressed: root.toggle()
        onOpenPressed: root.open()
        onClosePressed: root.close()
        
        signal toggle()
        signal open()
        signal close()
    }
    
    // Группа виджетов (перехватчик)
    MusicWidgetGroup {
        id: MusicWidgetGroup
        anchors.fill: parent
        anchors.margins: 12
        visible: false
        
        onTogglePressed: root.toggle()
        onOpenPressed: root.open()
        onClosePressed: root.close()
        
        signal toggle()
        signal open()
        signal close()
    }
    
    // Иконка звёздочки (индикатор)
    Rectangle {
        anchors.centerIn: parent
        width: 48
        height: 48
        radius: 24
        color: starState === "active" ? Appearance.colors.colPrimary : "#3a3a3a"
        
        ColumnLayout {
            anchors.centerIn: parent
            spacing: 0
            
            Rectangle { // Верхняя часть (полукруг)
                width: parent.width
                height: parent.height / 2
                radius: parent.width / 2
                color: parent.color
                clip: true
                
                Text {
                    anchors.centerIn: parent
                    text: "★"
                    font.pixelSize: parent.width * 0.45
                    font.family: "JetBrains Mono"
                    color: "#fff"
                }
            }
            
            Rectangle { // Нижняя часть (полукруг)
                width: parent.width
                height: parent.height / 2
                radius: parent.width / 2
                color: "transparent"
                
                Text {
                    anchors.centerIn: parent
                    text: "★"
                    font.pixelSize: parent.width * 0.45
                    font.family: "JetBrains Mono"
                    color: "#fff"
                    opacity: 0.7
                }
            }
        }
        
        // Клик по звёздочке (переключение)
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (starState === "active") {
                    favoritesWidget.toggle()
                    favoritesWidget.state = "detached"
                    root.starState = "detached"
                } else {
                    favoritesWidget.toggle()
                    favoritesWidget.state = "active"
                    root.starState = "active"
                }
            }
        }
        
        // Эффект свечения при наведении
        QtGraphicalEffects.Glow {
            target: parent
            radius: 20
            samples: 17
            glowPasses: 2
            source: parent
            color: starState === "active" ? "#FFD700" : "#404040"
            glowOpacity: 0.35
            sourceAlpha: 0 // Используем эффект поверх элемента
        }
    }
    
    // Обработчики IPC для левого модуля
    IpcHandler {
        id: leftIpcHandler
        targets: [qs.ii]
        
        onTogglePressed: root.toggle()
        onOpenPressed: root.open()
        onClosePressed: root.close()
        onDetachPressed: favoritesWidget.detach()
        onPinPressed: favoritesWidget.pin()
    }
    
    // Переключение между виджетами (музыка/звёздочки)
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        
        onClicked: {
            if (musicPlayerLeft.visible && starState === "active") {
                favoritesWidget.state = "active"
                root.starState = "active"
                musicPlayerLeft.visible = false
            } else if (!musicPlayerLeft.visible && starState === "detached") {
                favoritesWidget.state = "active"
                root.starState = "active"
            } else {
                musicPlayerLeft.toggle()
                root.open()
                if (starState === "active") {
                    favoritesWidget.visible = false
                    root.starState = "detached"
                } else {
                    favoritesWidget.visible = true
                    root.starState = "active"
                }
            }
        }
    }
}
