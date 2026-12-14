import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

ContentPage {
    id: page
    forceWidth: true

    readonly property var tb: Config.options.taskbar
    readonly property var look: Config.options.taskbar.look

    // ───────── Templates ─────────
    // A template = shape + colors. "glass" is the original look of the taskbar.
    readonly property var builtinPresets: [
        {
            id: "glass", name: Translation.tr("Water (glass)"), icon: "water_drop",
            widthPercent: 96, rounding: 18, margin: 8,
            colorSource: 0, customColor: "#1b1b1f", panelOpacity: 0.15, groupOpacity: 1, border: false
        },
        {
            id: "solid", name: Translation.tr("Solid"), icon: "rectangle",
            widthPercent: 100, rounding: 0, margin: 0,
            colorSource: 0, customColor: "#1b1b1f", panelOpacity: 1, groupOpacity: 1, border: false
        },
        {
            id: "acrylic", name: Translation.tr("Acrylic (floating)"), icon: "blur_on",
            widthPercent: 96, rounding: 18, margin: 8,
            colorSource: 0, customColor: "#1b1b1f", panelOpacity: 0.55, groupOpacity: 0.6, border: true
        },
        {
            id: "midnight", name: Translation.tr("Midnight"), icon: "dark_mode",
            widthPercent: 100, rounding: 0, margin: 0,
            colorSource: 2, customColor: "#0b0b10", panelOpacity: 0.85, groupOpacity: 0.5, border: false
        },
        {
            id: "accent", name: Translation.tr("Accent"), icon: "palette",
            widthPercent: 100, rounding: 0, margin: 0,
            colorSource: 1, customColor: "#1b1b1f", panelOpacity: 0.8, groupOpacity: 0.5, border: false
        },
        {
            id: "island", name: Translation.tr("Island"), icon: "rounded_corner",
            widthPercent: 80, rounding: 24, margin: 10,
            colorSource: 0, customColor: "#1b1b1f", panelOpacity: 0.7, groupOpacity: 0.7, border: true
        },
        {
            id: "invisible", name: Translation.tr("Invisible"), icon: "visibility_off",
            widthPercent: 100, rounding: 0, margin: 0,
            colorSource: 0, customColor: "#1b1b1f", panelOpacity: 0, groupOpacity: 1, border: false
        }
    ]

    function findPreset(id) {
        const builtin = builtinPresets.find(p => p.id === id);
        if (builtin)
            return builtin;
        return (tb.userPresets ?? []).find(p => p.id === id);
    }

    function applyPreset(p) {
        if (!p)
            return;
        tb.widthPercent = p.widthPercent;
        tb.rounding = p.rounding;
        tb.margin = p.margin;
        look.colorSource = p.colorSource;
        look.customColor = p.customColor;
        look.panelOpacity = p.panelOpacity;
        look.groupOpacity = p.groupOpacity;
        look.border = p.border;
        look.preset = p.id;
    }

    function saveCurrentAsPreset(name) {
        const list = tb.userPresets ?? [];
        const p = {
            id: "user-" + Date.now(),
            name: name.trim().length > 0 ? name.trim() : Translation.tr("My template %1").arg(list.length + 1),
            icon: "bookmark",
            widthPercent: tb.widthPercent,
            rounding: tb.rounding,
            margin: tb.margin,
            colorSource: look.colorSource,
            customColor: look.customColor.toString(),
            panelOpacity: look.panelOpacity,
            groupOpacity: look.groupOpacity,
            border: look.border
        };
        tb.userPresets = [...list, p];
        look.preset = p.id;
    }

    function deleteCurrentUserPreset() {
        const list = tb.userPresets ?? [];
        tb.userPresets = list.filter(p => p.id !== look.preset);
        look.preset = "custom";
    }

    // Writes a value and marks the look as "custom" if it actually changed
    function setValue(obj, key, value) {
        if (obj[key] === value)
            return;
        obj[key] = value;
        look.preset = "custom";
    }

    ContentSection {
        icon: "bottom_app_bar"
        title: Translation.tr("Unified taskbar")

        ConfigSwitch {
            buttonIcon: "dock_to_bottom"
            text: Translation.tr("Use unified taskbar (replaces bar and dock)")
            checked: Config.options.taskbar.enable
            onCheckedChanged: {
                Config.options.taskbar.enable = checked;
            }
        }
    }

    ContentSection {
        icon: "open_with"
        title: Translation.tr("Panel position")

        ConfigSelectionArray {
            currentValue: (Config.options.bar.bottom ? 1 : 0) | (Config.options.bar.vertical ? 2 : 0)
            onSelected: newValue => {
                Config.options.bar.bottom = (newValue & 1) !== 0;
                Config.options.bar.vertical = (newValue & 2) !== 0;
            }
            options: [
                { displayName: Translation.tr("Top"), icon: "vertical_align_top", value: 0 },
                { displayName: Translation.tr("Bottom"), icon: "vertical_align_bottom", value: 1 },
                { displayName: Translation.tr("Left"), icon: "align_horizontal_left", value: 2 },
                { displayName: Translation.tr("Right"), icon: "align_horizontal_right", value: 3 }
            ]
        }
    }

    ContentSection {
        icon: "style"
        title: Translation.tr("Templates")

        ContentSubsection {
            title: Translation.tr("Built-in")
            ConfigSelectionArray {
                currentValue: page.look.preset
                onSelected: newValue => page.applyPreset(page.findPreset(newValue))
                options: page.builtinPresets.map(p => ({
                    displayName: p.name,
                    icon: p.icon,
                    value: p.id
                }))
            }
        }

        ContentSubsection {
            title: Translation.tr("My templates")
            visible: (page.tb.userPresets ?? []).length > 0
            ConfigSelectionArray {
                currentValue: page.look.preset
                onSelected: newValue => page.applyPreset(page.findPreset(newValue))
                options: (page.tb.userPresets ?? []).map(p => ({
                    displayName: p.name,
                    icon: p.icon ?? "bookmark",
                    value: p.id
                }))
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            MaterialTextField {
                id: presetNameField
                Layout.fillWidth: true
                placeholderText: Translation.tr("Template name")
                onAccepted: saveButton.clicked()
            }
            RippleButtonWithIcon {
                id: saveButton
                materialIcon: "save"
                mainText: Translation.tr("Save current")
                onClicked: {
                    page.saveCurrentAsPreset(presetNameField.text);
                    presetNameField.text = "";
                }
            }
            RippleButtonWithIcon {
                visible: page.look.preset.startsWith("user-")
                materialIcon: "delete"
                mainText: Translation.tr("Delete")
                onClicked: page.deleteCurrentUserPreset()
            }
        }
    }

    ContentSection {
        icon: "format_color_fill"
        title: Translation.tr("Color and transparency")

        ContentSubsection {
            title: Translation.tr("Color")
            ConfigSelectionArray {
                currentValue: page.look.colorSource
                onSelected: newValue => page.setValue(page.look, "colorSource", newValue)
                options: [
                    {
                        displayName: Translation.tr("Theme"),
                        icon: "wallpaper",
                        value: 0
                    },
                    {
                        displayName: Translation.tr("Accent"),
                        icon: "palette",
                        value: 1
                    },
                    {
                        displayName: Translation.tr("Custom"),
                        icon: "colorize",
                        value: 2
                    }
                ]
            }
        }

        ContentSubsection {
            title: Translation.tr("Custom color")
            visible: page.look.colorSource === 2

            Flow {
                Layout.fillWidth: true
                spacing: 6

                Repeater {
                    model: ["#000000", "#0b0b10", "#1b1b1f", "#2b2d42", "#1e3a5f", "#0f4c5c", "#2d6a4f", "#5a189a", "#7b2cbf", "#9d0208", "#e85d04", "#ffffff"]
                    delegate: Rectangle {
                        required property string modelData
                        width: 30
                        height: 30
                        radius: 15
                        color: modelData
                        border.width: page.look.customColor.toString().toLowerCase() === modelData ? 3 : 1
                        border.color: page.look.customColor.toString().toLowerCase() === modelData
                            ? Appearance.colors.colPrimary : Appearance.colors.colOutlineVariant
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: page.setValue(page.look, "customColor", parent.modelData)
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Rectangle {
                    width: 30
                    height: 30
                    radius: 15
                    color: page.look.customColor
                    border.width: 1
                    border.color: Appearance.colors.colOutlineVariant
                }
                MaterialTextField {
                    id: hexField
                    Layout.fillWidth: true
                    placeholderText: Translation.tr("Hex color, e.g. #1b1b1f (Enter to apply)")
                    text: page.look.customColor
                    onAccepted: {
                        const value = text.trim();
                        if (/^#?([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(value))
                            page.setValue(page.look, "customColor", value.startsWith("#") ? value : "#" + value);
                    }
                }
            }
        }

        ConfigSlider {
            buttonIcon: "opacity"
            text: Translation.tr("Panel opacity")
            textWidth: 180
            from: 0
            to: 1
            value: page.look.panelOpacity
            onValueChanged: page.setValue(page.look, "panelOpacity", Math.round(value * 100) / 100)
        }
        ConfigSlider {
            buttonIcon: "layers"
            text: Translation.tr("Widget backgrounds opacity")
            textWidth: 180
            from: 0
            to: 1
            value: page.look.groupOpacity
            onValueChanged: page.setValue(page.look, "groupOpacity", Math.round(value * 100) / 100)
        }
        ConfigSwitch {
            buttonIcon: "border_style"
            text: Translation.tr("Thin border")
            checked: page.look.border
            onCheckedChanged: page.setValue(page.look, "border", checked)
        }
    }

    ContentSection {
        icon: "aspect_ratio"
        title: Translation.tr("Size and shape")

        ConfigSpinBox {
            icon: "width"
            text: Translation.tr("Width (% of screen)")
            value: page.tb.widthPercent
            from: 30
            to: 100
            stepSize: 2
            onValueChanged: page.setValue(page.tb, "widthPercent", value)
        }
        ConfigSpinBox {
            icon: "height"
            text: Translation.tr("Height (px)")
            value: page.tb.height
            from: 36
            to: 72
            stepSize: 2
            onValueChanged: Config.options.taskbar.height = value
        }
        ConfigSpinBox {
            icon: "rounded_corner"
            text: Translation.tr("Corner rounding (0 = square)")
            value: page.tb.rounding
            from: 0
            to: 36
            stepSize: 2
            onValueChanged: page.setValue(page.tb, "rounding", value)
        }
        ConfigSpinBox {
            icon: "padding"
            text: Translation.tr("Gap from screen bottom (0 = attached)")
            value: page.tb.margin
            from: 0
            to: 30
            stepSize: 1
            onValueChanged: page.setValue(page.tb, "margin", value)
        }
        ConfigSpinBox {
            icon: "vertical_align_bottom"
            text: Translation.tr("Gap between windows and panel (px, floating panel only)")
            enabled: page.tb.margin > 0
            value: page.tb.windowGap
            from: -20
            to: 80
            stepSize: 2
            onValueChanged: Config.options.taskbar.windowGap = value
        }
    }

    ContentSection {
        icon: "view_column"
        title: Translation.tr("Content")

        ConfigSwitch {
            buttonIcon: "format_align_center"
            text: Translation.tr("Center apps")
            checked: Config.options.taskbar.centerApps
            onCheckedChanged: Config.options.taskbar.centerApps = checked
        }
        ConfigSpinBox {
            icon: "music_note"
            text: Translation.tr("Music widget width (0 = hidden)")
            value: Config.options.taskbar.mediaWidth
            from: 0
            to: 500
            stepSize: 20
            onValueChanged: Config.options.taskbar.mediaWidth = value
        }
    }

    ContentSection {
        icon: "workspaces"
        title: Translation.tr("Workspace indicator")

        ConfigSwitch {
            buttonIcon: "visibility"
            text: Translation.tr("Show at the top when switching workspaces")
            checked: Config.options.taskbar.workspacePopup.enable
            onCheckedChanged: Config.options.taskbar.workspacePopup.enable = checked
        }
        ConfigSpinBox {
            icon: "timer"
            text: Translation.tr("Show duration (ms)")
            value: Config.options.taskbar.workspacePopup.duration
            from: 500
            to: 5000
            stepSize: 250
            onValueChanged: Config.options.taskbar.workspacePopup.duration = value
        }
    }
}
