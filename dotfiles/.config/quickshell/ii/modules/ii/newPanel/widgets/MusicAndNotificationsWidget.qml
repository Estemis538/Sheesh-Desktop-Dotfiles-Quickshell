import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root
    property real width: parent.width * 0.98
    
    // Состояние: active / detached
    property string musicState: "active"
    
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 16
        
        // МУЗЫКАЛЬНЫЙ ПЛЕЕР
        Music {
            id: musicPlayer
            Layout.fillWidth: true
            Layout.preferredHeight: 140
            visible: musicState === "active"
            
            onTogglePressed: root.toggle()
            onOpenPressed: root.open()
            onClosePressed: root.close()
            
            signal toggle()
            signal open()
            signal close()
        }
        
        // УВЕДОМЛЕНИЯ (включены по умолчанию)
        NotificationList {
            id: notificationList
            Layout.fillWidth: true
            Layout.fillHeight: true
            
            onTogglePressed: root.toggle()
            onOpenPressed: root.open()
            onClosePressed: root.close()
            
            signal toggle()
            signal open()
            signal close()
        }
    }
    
    // Обработчики IPC для центрального модуля
    IpcHandler {
        id: centerIpcHandler
        targets: [qs.ii]
        
        onTogglePressed: root.toggle()
        onOpenPressed: root.open()
        onClosePressed: root.close()
    }
    
    // Переключение между музыкой и уведомлениями
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        
        onClicked: {
            if (musicState === "active") {
                musicPlayer.toggle()
                musicPlayer.state = "detached"
                root.musicState = "detached"
            } else {
                musicPlayer.toggle()
                musicPlayer.state = "active"
                root.musicState = "active"
            }
        }
    }
}
