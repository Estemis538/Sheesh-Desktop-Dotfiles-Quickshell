pragma ComponentBehavior: Bound
import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

Item {
    id: root
    property real maxWindowPreviewHeight: 200
    property real maxWindowPreviewWidth: 300
    property real windowControlsHeight: 30
    property real buttonPadding: 5
    property bool isVertical: false  // Set to true for left/right dock positions
    property bool fitButtonsToHeight: false // Taskbar: make buttons exactly as tall as the list
    property bool barAtStart: false // Bar on the top (horizontal) / left (vertical) edge: popups open towards the screen center

    // Popup placement relative to the bar window
    readonly property real barWindowWidth: root.QsWindow.window?.width ?? 1
    readonly property real barWindowHeight: root.QsWindow.window?.height ?? 1
    readonly property int popupGravity: !barAtStart ? (isVertical ? (Edges.Bottom | Edges.Left) : (Edges.Top | Edges.Right))
        : (Edges.Bottom | Edges.Right)
    readonly property real popupRectX: (isVertical && barAtStart) ? barWindowWidth : 0
    readonly property real popupRectY: (!isVertical && barAtStart) ? barWindowHeight : 0

    property Item lastHoveredButton: null
    property Item activeContextMenuButton: null
    property bool buttonHovered: false
    property bool requestDockShow: previewPopup.show || contextMenuPopup.show || tooltipPopup.show

    Layout.fillHeight: !isVertical
    Layout.fillWidth: isVertical
    Layout.topMargin: isVertical ? 0 : Appearance.sizes.hyprlandGapsOut
    Layout.leftMargin: isVertical ? Appearance.sizes.hyprlandGapsOut : 0
    implicitWidth: isVertical ? listView.implicitWidth : listView.implicitWidth
    implicitHeight: isVertical ? listView.implicitHeight : listView.implicitHeight

    function popupCenterXForButton(button) {
        if (!button || !root.QsWindow)
            return 0;
        if (root.isVertical)
            return root.QsWindow.mapFromItem(button, 0, button.height / 2).y;
        return root.QsWindow.mapFromItem(button, button.width / 2, 0).x;
    }

    StyledListView {
        id: listView
        spacing: 2
        orientation: root.isVertical ? ListView.Vertical : ListView.Horizontal
        anchors {
            top: root.isVertical ? undefined : parent.top
            bottom: root.isVertical ? undefined : parent.bottom
            left: root.isVertical ? parent.left : undefined
            right: root.isVertical ? parent.right : undefined
        }
        implicitWidth: root.isVertical ? parent.width : contentWidth
        implicitHeight: root.isVertical ? contentHeight : parent.height

        Behavior on implicitWidth {
            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
        }
        Behavior on implicitHeight {
            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
        }

        model: ScriptModel {
            objectProp: "appId"
            values: TaskbarApps.apps
        }
        delegate: DockAppButton {
            required property var modelData
            appToplevel: modelData
            appListRoot: root
            height: (root.fitButtonsToHeight && !root.isVertical) ? listView.height : implicitHeight

            topInset: root.isVertical ? (root.buttonPadding) : (Appearance.sizes.hyprlandGapsOut + root.buttonPadding)
            bottomInset: root.isVertical ? (root.buttonPadding) : (Appearance.sizes.hyprlandGapsOut + root.buttonPadding)
            leftInset: root.isVertical ? (Appearance.sizes.hyprlandGapsOut + root.buttonPadding) : root.buttonPadding
            rightInset: root.isVertical ? (Appearance.sizes.hyprlandGapsOut + root.buttonPadding) : root.buttonPadding
        }
    }

    PopupWindow {
        id: previewPopup
        property var appTopLevel: root.lastHoveredButton?.appToplevel

        property bool shouldShow: (popupMouseArea.containsMouse || root.buttonHovered) && appTopLevel && appTopLevel.toplevels && appTopLevel.toplevels.length > 0

        property bool show: false
        property real cachedCenterX: 0

        Connections {
            target: root
            function onLastHoveredButtonChanged() {
                if (root.lastHoveredButton && root.QsWindow)
                    previewPopup.cachedCenterX = root.popupCenterXForButton(root.lastHoveredButton);
            }
            function onButtonHoveredChanged() {
                if (root.buttonHovered && root.lastHoveredButton && root.QsWindow)
                    previewPopup.cachedCenterX = root.popupCenterXForButton(root.lastHoveredButton);
                updateTimer.restart();
            }
        }

        onShouldShowChanged: {
            updateTimer.restart();
        }

        Timer {
            id: updateTimer
            interval: 100
            onTriggered: {
                previewPopup.show = previewPopup.shouldShow;
            }
        }

        anchor {
            window: root.QsWindow.window
            adjustment: PopupAdjustment.None
            gravity: root.popupGravity
            edges: Edges.Top | Edges.Left
            rect.x: root.popupRectX
            rect.y: root.popupRectY
        }

        visible: popupBackground.opacity > 0
        color: "transparent"
        implicitWidth: root.isVertical ? popupMouseArea.implicitWidth : root.barWindowWidth
        implicitHeight: root.isVertical ? root.barWindowHeight : (popupMouseArea.implicitHeight + root.windowControlsHeight + Appearance.sizes.elevationMargin * 2)

        MouseArea {
            id: popupMouseArea
            anchors.bottom: root.isVertical ? undefined : parent.bottom
            implicitWidth: popupBackground.implicitWidth + Appearance.sizes.elevationMargin * 2
            implicitHeight: root.maxWindowPreviewHeight + root.windowControlsHeight + Appearance.sizes.elevationMargin * 2
            hoverEnabled: true
            x: root.isVertical ? 0 : previewPopup.cachedCenterX - width / 2
            y: root.isVertical ? Math.max(0, Math.min(root.barWindowHeight - height, previewPopup.cachedCenterX - height / 2)) : 0

            StyledRectangularShadow {
                target: popupBackground
                opacity: previewPopup.show ? 1 : 0
                visible: opacity > 0
                Behavior on opacity {
                    animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                }
            }

            Rectangle {
                id: popupBackground
                property real padding: 5
                opacity: previewPopup.show ? 1 : 0
                visible: opacity > 0
                Behavior on opacity {
                    animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                }
                clip: true
                color: Appearance.m3colors.m3surfaceContainer
                radius: Appearance.rounding.normal
                anchors.bottom: parent.bottom
                anchors.bottomMargin: Appearance.sizes.elevationMargin
                anchors.horizontalCenter: parent.horizontalCenter
                implicitHeight: previewRowLayout.implicitHeight + padding * 2
                implicitWidth: previewRowLayout.implicitWidth + padding * 2
                Behavior on implicitWidth {
                    animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                }
                Behavior on implicitHeight {
                    animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                }

                RowLayout {
                    id: previewRowLayout
                    anchors.centerIn: parent
                    Repeater {
                        model: ScriptModel {
                            values: previewPopup.appTopLevel?.toplevels ?? []
                        }
                        RippleButton {
                            id: windowButton
                            Layout.fillHeight: true
                            required property var modelData
                            padding: 0
                            middleClickAction: () => {
                                windowButton.modelData?.close();
                            }
                            onClicked: {
                                if (windowButton.modelData) {
                                    var address = "";
                                    if (windowButton.modelData.HyprlandToplevel) {
                                        address = "0x" + windowButton.modelData.HyprlandToplevel.address;
                                    } else {
                                        for (var i = 0; i < HyprlandData.windowList.length; i++) {
                                            var win = HyprlandData.windowList[i];
                                            if (win.class.toLowerCase() === windowButton.modelData.appId.toLowerCase() && win.title === windowButton.modelData.title) {
                                                address = win.address;
                                                break;
                                            }
                                        }
                                    }

                                    if (address !== "") {
                                        var winData = HyprlandData.windowByAddress[address];
                                        if (winData && winData.workspace && winData.workspace.name === "special:minimized") {
                                            Hyprland.dispatch(`hl.dsp.window.move({ workspace = ${HyprlandData.activeWorkspace.id}, follow = true, window = 'address:${address}' })`);
                                            return;
                                        }
                                    }
                                    windowButton.modelData.activate();
                                }
                            }
                            contentItem: ColumnLayout {
                                implicitWidth: screencopyView.implicitWidth
                                implicitHeight: screencopyView.implicitHeight

                                ButtonGroup {
                                    contentWidth: parent.width - anchors.margins * 2
                                    StyledText {
                                        Layout.margins: 5
                                        Layout.fillWidth: true
                                        font.pixelSize: Appearance.font.pixelSize.small
                                        text: windowButton.modelData?.title
                                        elide: Text.ElideRight
                                        color: Appearance.m3colors.m3onSurface
                                    }
                                    GroupButton {
                                        id: closeButton
                                        colBackground: ColorUtils.transparentize(Appearance.colors.colSurfaceContainer)
                                        baseWidth: root.windowControlsHeight
                                        baseHeight: root.windowControlsHeight
                                        buttonRadius: Appearance.rounding.full
                                        contentItem: MaterialSymbol {
                                            anchors.centerIn: parent
                                            horizontalAlignment: Text.AlignHCenter
                                            text: "close"
                                            iconSize: Appearance.font.pixelSize.normal
                                            color: Appearance.m3colors.m3onSurface
                                        }
                                        onClicked: {
                                            windowButton.modelData?.close();
                                        }
                                    }
                                }
                                Item {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    implicitHeight: screencopyView.height
                                    implicitWidth: screencopyView.width
                                    ScreencopyView {
                                        id: screencopyView
                                        anchors.centerIn: parent
                                        captureSource: windowButton.modelData
                                        live: true
                                        paintCursor: true
                                        constraintSize: Qt.size(root.maxWindowPreviewWidth, root.maxWindowPreviewHeight)
                                        layer.enabled: true
                                        layer.effect: OpacityMask {
                                            maskSource: Rectangle {
                                                width: screencopyView.width
                                                height: screencopyView.height
                                                radius: Appearance.rounding.small
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    PopupWindow {
        id: contextMenuPopup
        property var appTopLevel: root.activeContextMenuButton?.appToplevel
        property bool show: root.activeContextMenuButton !== null
        property real cachedCenterX: 0

        Connections {
            target: root
            function onActiveContextMenuButtonChanged() {
                if (root.activeContextMenuButton && root.QsWindow) {
                    contextMenuPopup.cachedCenterX = root.popupCenterXForButton(root.activeContextMenuButton);
                }
            }
        }

        anchor {
            window: root.QsWindow.window
            adjustment: PopupAdjustment.None
            gravity: root.popupGravity
            edges: Edges.Top | Edges.Left
            rect.x: root.popupRectX
            rect.y: root.popupRectY
        }

        visible: contextMenuBackground.opacity > 0
        color: "transparent"
        implicitWidth: root.isVertical ? contextMenuMouseArea.implicitWidth : root.barWindowWidth
        implicitHeight: root.isVertical ? root.barWindowHeight : (contextMenuMouseArea.implicitHeight + Appearance.sizes.elevationMargin * 2)

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onPressed: root.activeContextMenuButton = null
        }

        MouseArea {
            id: contextMenuMouseArea
            anchors.bottom: root.isVertical ? undefined : parent.bottom
            implicitWidth: contextMenuBackground.implicitWidth + Appearance.sizes.elevationMargin * 2
            implicitHeight: contextMenuBackground.implicitHeight + Appearance.sizes.elevationMargin * 2
            hoverEnabled: true
            x: root.isVertical ? 0 : contextMenuPopup.cachedCenterX - width / 2
            y: root.isVertical ? Math.max(0, Math.min(root.barWindowHeight - height, contextMenuPopup.cachedCenterX - height / 2)) : 0

            StyledRectangularShadow {
                target: contextMenuBackground
                opacity: contextMenuPopup.show ? 1 : 0
                visible: opacity > 0
                Behavior on opacity {
                    animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                }
            }

            Rectangle {
                id: contextMenuBackground
                property real padding: 6
                opacity: contextMenuPopup.show ? 1 : 0
                visible: opacity > 0
                Behavior on opacity {
                    animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                }
                clip: true
                color: Appearance.m3colors.m3surfaceContainer
                radius: Appearance.rounding.normal
                anchors.bottom: parent.bottom
                anchors.bottomMargin: Appearance.sizes.elevationMargin
                anchors.horizontalCenter: parent.horizontalCenter
                implicitHeight: contextMenuLayout.implicitHeight + padding * 2
                implicitWidth: contextMenuLayout.implicitWidth + padding * 2

                ColumnLayout {
                    id: contextMenuLayout
                    anchors.centerIn: parent
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 8
                        Layout.rightMargin: 4
                        Layout.topMargin: 2
                        
                        StyledText {
                            text: root.activeContextMenuButton?.desktopEntry?.name || "Меню"
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            font.pixelSize: Appearance.font.pixelSize.small
                            color: Appearance.colors.colSubtext
                        }

                        GroupButton {
                            baseWidth: 24
                            baseHeight: 24
                            buttonRadius: Appearance.rounding.full
                            contentItem: MaterialSymbol {
                                text: "close"
                                iconSize: 14
                                horizontalAlignment: Text.AlignHCenter
                                color: Appearance.colors.colSubtext
                            }
                            onClicked: root.activeContextMenuButton = null
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 1
                        color: Appearance.colors.colLayer0Border
                    }

                    RippleButton {
                        Layout.fillWidth: true
                        implicitHeight: 36
                        buttonRadius: Appearance.rounding.small
                        horizontalPadding: 12
                        contentItem: RowLayout {
                            spacing: 8
                            MaterialSymbol {
                                text: "add"
                                iconSize: 18
                                color: Appearance.colors.colOnSurface
                            }
                            StyledText {
                                text: "Открыть новое окно"
                                color: Appearance.colors.colOnSurface
                                Layout.fillWidth: true
                            }
                        }
                        onClicked: {
                            root.activeContextMenuButton?.desktopEntry?.execute();
                            root.activeContextMenuButton = null;
                        }
                    }

                    RippleButton {
                        Layout.fillWidth: true
                        implicitHeight: 36
                        buttonRadius: Appearance.rounding.small
                        horizontalPadding: 12
                        contentItem: RowLayout {
                            spacing: 8
                            MaterialSymbol {
                                text: "push_pin"
                                iconSize: 18
                                color: Appearance.colors.colOnSurface
                            }
                            StyledText {
                                text: TaskbarApps.isPinned(contextMenuPopup.appTopLevel?.appId || "") ? "Открепить" : "Закрепить"
                                color: Appearance.colors.colOnSurface
                                Layout.fillWidth: true
                            }
                        }
                        onClicked: {
                            if (contextMenuPopup.appTopLevel) {
                                TaskbarApps.togglePin(contextMenuPopup.appTopLevel.appId);
                            }
                            root.activeContextMenuButton = null;
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 1
                        color: Appearance.colors.colLayer0Border
                    }

                    RippleButton {
                        Layout.fillWidth: true
                        implicitHeight: 36
                        buttonRadius: Appearance.rounding.small
                        horizontalPadding: 12
                        contentItem: RowLayout {
                            spacing: 8
                            MaterialSymbol {
                                text: "close"
                                iconSize: 18
                                color: Appearance.m3colors.m3error
                            }
                            StyledText {
                                text: "Закрыть"
                                color: Appearance.m3colors.m3error
                                Layout.fillWidth: true
                            }
                        }
                        onClicked: {
                            if (contextMenuPopup.appTopLevel && contextMenuPopup.appTopLevel.toplevels) {
                                for (let i = 0; i < contextMenuPopup.appTopLevel.toplevels.length; i++) {
                                    contextMenuPopup.appTopLevel.toplevels[i].close();
                                }
                            }
                            root.activeContextMenuButton = null;
                        }
                    }
                }
            }
        }
    }

    // ── App name tooltip popup ──────────────────────────────────────────────
    PopupWindow {
        id: tooltipPopup

        property bool show: false
        property real cachedCenterX: 0
        property string appName: ""

        property bool shouldShow: root.buttonHovered
            && root.lastHoveredButton !== null
            && !previewPopup.show
            && !contextMenuPopup.show

        Connections {
            target: root
            function onLastHoveredButtonChanged() {
                if (root.lastHoveredButton) {
                    tooltipPopup.appName = root.lastHoveredButton.desktopEntry?.name
                        ?? root.lastHoveredButton.appToplevel?.appId
                        ?? ""
                    if (root.QsWindow)
                        tooltipPopup.cachedCenterX = root.popupCenterXForButton(root.lastHoveredButton)
                }
                tooltipDelayTimer.restart()
            }
            function onButtonHoveredChanged() {
                if (root.buttonHovered) {
                    if (root.lastHoveredButton) {
                        tooltipPopup.appName = root.lastHoveredButton.desktopEntry?.name
                            ?? root.lastHoveredButton.appToplevel?.appId
                            ?? ""
                        if (root.QsWindow)
                            tooltipPopup.cachedCenterX = root.popupCenterXForButton(root.lastHoveredButton)
                    }
                    tooltipDelayTimer.restart()
                } else {
                    tooltipDelayTimer.stop()
                    tooltipPopup.show = false
                }
            }
        }

        onShouldShowChanged: {
            if (!shouldShow) {
                tooltipDelayTimer.stop()
                tooltipPopup.show = false
            }
        }

        Timer {
            id: tooltipDelayTimer
            interval: 1000
            repeat: false
            onTriggered: {
                if (tooltipPopup.shouldShow)
                    tooltipPopup.show = true
            }
        }

        anchor {
            window: root.QsWindow.window
            adjustment: PopupAdjustment.None
            gravity: root.popupGravity
            edges: Edges.Top | Edges.Left
            rect.x: root.popupRectX
            rect.y: root.popupRectY
        }

        visible: tooltipBg.opacity > 0 && tooltipPopup.appName !== ""
        color: "transparent"
        implicitWidth: root.isVertical ? (tooltipBg.implicitWidth + Appearance.sizes.elevationMargin * 2 + 14) : root.barWindowWidth
        implicitHeight: root.isVertical ? root.barWindowHeight : (tooltipBg.implicitHeight + Appearance.sizes.elevationMargin * 2 + 14)

        Item {
            anchors.bottom: root.isVertical ? undefined : parent.bottom
            anchors.bottomMargin: Appearance.sizes.elevationMargin + 14
            width: tooltipBg.implicitWidth
            height: tooltipBg.implicitHeight
            x: root.isVertical ? (root.barAtStart ? Appearance.sizes.elevationMargin + 14 : 0) : tooltipPopup.cachedCenterX - tooltipBg.implicitWidth / 2
            y: root.isVertical ? tooltipPopup.cachedCenterX - tooltipBg.implicitHeight / 2 : 0

            Rectangle {
                id: tooltipBg
                implicitWidth: tooltipLabel.implicitWidth + 20
                implicitHeight: tooltipLabel.implicitHeight + 10
                radius: Appearance.rounding.small
                color: Appearance.colors.colLayer0
                border.color: Appearance.colors.colLayer0Border
                border.width: 1
                opacity: tooltipPopup.show ? 1 : 0
                visible: opacity > 0

                Behavior on opacity {
                    NumberAnimation { duration: 120; easing.type: Easing.OutQuad }
                }

                layer.enabled: true
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowColor: Qt.rgba(0, 0, 0, 0.30)
                    shadowBlur: 0.7
                    shadowVerticalOffset: 2
                    shadowHorizontalOffset: 0
                }

                Text {
                    id: tooltipLabel
                    anchors.centerIn: parent
                    text: tooltipPopup.appName
                    font.family: Appearance.font.family.main
                    font.pixelSize: Appearance.font.pixelSize.small
                    font.weight: Font.Medium
                    color: Appearance.colors.colOnLayer0
                    horizontalAlignment: Text.AlignHCenter
                }
            }
        }
    }
}
