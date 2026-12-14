import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root
    property real width: parent.width * 0.98
    
    // Состояние: active / detached
    property string trayState: "active"
    
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 16
        
        // ТРЕЙ (уведомления, быстрые действия)
        QuickToggles {
            id: quickToggles
            Layout.fillWidth: true
            Layout.minimumHeight: 60
            
            onTogglePressed: root.toggle()
            onOpenPressed: root.open()
            onClosePressed: root.close()
            
            signal toggle()
            signal open()
            signal close()
        }
        
        // ВРЕМЯ и ДАТА (цифровые часы на панели)
        ClockWidget {
            id: clockWidget
            Layout.fillWidth: true
            Layout.minimumHeight: 48
            
            font.pixelSize: 32
            font.family: "JetBrains Mono"
            
            // Цифровое время
            Text {
                anchors.left: parent.left
                anchors.leftMargin: 12
                text: clockText || "00:00:00"
                color: Appearance.colors.textPrimary
                horizontalAlignment: Text.AlignLeft
            }
            
            // Дата (менее значимая)
            Text {
                anchors.right: parent.right
                anchors.rightMargin: 12
                text: clockDate || "Dec 5, 2026"
                color: Appearance.colors.textSecondary
                horizontalAlignment: Text.AlignRight
            }
            
            onTogglePressed: root.toggle()
            onOpenPressed: root.open()
            onClosePressed: root.close()
            
            signal toggle()
            signal open()
            signal close()
        }
        
        // БАТАРЕЯ и СЕТЬ
        SystemTray {
            id: systemTray
            Layout.fillWidth: true
            
            onTogglePressed: root.toggle()
            onOpenPressed: root.open()
            onClosePressed: root.close()
            
            signal toggle()
            signal open()
            signal close()
        }
    }
    
    // Обработчики IPC для правого модуля
    IpcHandler {
        id: rightIpcHandler
        targets: [qs.ii]
        
        onTogglePressed: root.toggle()
        onOpenPressed: root.open()
        onClosePressed: root.close()
        onDetachPressed: systemTray.detach()
        onPinPressed: systemTray.pin()
    }
    
    // Переключение состояния (актив/деактив)
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        
        onClicked: {
            if (trayState === "active") {
                quickToggles.state = "detached"
                root.trayState = "detached"
            } else {
                quickToggles.state = "active"
                root.trayState = "active"
            }
        }
    }
}
