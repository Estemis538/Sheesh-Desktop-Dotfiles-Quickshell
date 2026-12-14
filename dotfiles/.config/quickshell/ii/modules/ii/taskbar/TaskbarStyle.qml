pragma Singleton

import QtQuick
import Quickshell
import qs.modules.common
import qs.modules.common.functions

// Colors of the unified taskbar, computed from Config.options.taskbar.look
Singleton {
    id: root

    readonly property var look: Config.options.taskbar.look

    readonly property color baseColor: {
        switch (root.look.colorSource) {
        case 1:
            return Appearance.m3colors.m3primaryContainer;
        case 2:
            return root.look.customColor;
        default:
            return Appearance.colors.colLayer0Base;
        }
    }
    readonly property color panelColor: ColorUtils.applyAlpha(root.baseColor, root.look.panelOpacity)
    readonly property color groupColor: ColorUtils.applyAlpha(Appearance.colors.colLayer1, Appearance.colors.colLayer1.a * root.look.groupOpacity)
    readonly property color borderColor: ColorUtils.applyAlpha(Appearance.colors.colOnLayer0, root.look.border ? 0.15 : 0)
}
