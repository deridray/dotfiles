import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

ColumnLayout {
    id: editor
    property string target: ""
    readonly property bool global: target === ""
    readonly property bool consoleFont: ["dashboard", "controlCenter", "settings", "launcher", "trayMenu", "powerMenu"].includes(target)
    readonly property string currentFont: consoleFont ? (Theme.overrideFor(target).font || Theme.monoFamily)
                                                       : Theme.fontFor(target)
    Layout.fillWidth: true
    spacing: 10

    SettingsSection { title: "Typography" }
    RowLayout {
        Layout.fillWidth: true
        DashMono { section: "settings"; text: "font"; Layout.preferredWidth: 174 }
        TextInput {
            id: family
            Layout.fillWidth: true
            Layout.preferredHeight: 32
            verticalAlignment: TextInput.AlignVCenter
            text: editor.currentFont
            font.family: Theme.overrideFor("settings").font || Theme.monoFamily
            font.pixelSize: Theme.fontSizeFor("settings")
            color: Theme.textOnSurface
            selectionColor: Theme.primary
            selectedTextColor: Theme.textOnPrimary
            clip: true
            onEditingFinished: {
                const value = text.trim();
                if (value !== editor.currentFont) {
                    if (editor.global) {
                        if (value) Theme.setGlobalFont(value);
                    } else if (!value) Theme.clearOverrideKey(editor.target, "font");
                    else Theme.setOverride(editor.target, "font", value);
                }
                text = Qt.binding(() => editor.currentFont);
            }
            onAccepted: focus = false
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: family.activeFocus ? Theme.primary : Theme.outlineVariant
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        DashMono { section: "settings"; text: "font weight"; Layout.preferredWidth: 174 }
        SettingSlider {
            Layout.fillWidth: true
            from: 100; to: 900; stepSize: 100
            value: Theme.fontWeightFor(editor.target)
            onEdited: value => {
                if (editor.global) Theme.setGlobalFontWeight(value);
                else Theme.setOverride(editor.target, "fontWeight", value);
            }
        }
        DashMono {
            section: "settings"
            Layout.preferredWidth: 78
            horizontalAlignment: Text.AlignRight
            text: String(Theme.fontWeightFor(editor.target))
            color: Theme.textOnSurfaceVariant
        }
    }

    Repeater {
        model: [["fontSize", "font size", 9, 22]]
        delegate: metric
    }
    SettingsSection { title: Theme.isNestedElement(editor.target) ? "Spacing" : "Shape and spacing" }
    Repeater {
        model: [
            ["radius", "rounding", 0, 32],
            ["opacity", "background opacity", 0.3, 1],
            ["spacing", "spacing", 0, 24],
            ["margin", "outer margin", 0, 32],
            ["padding", "padding", 0, 24]
        ]
        delegate: metric
    }
    Component {
        id: metric
        RowLayout {
            id: field
            required property var modelData
            readonly property string key: modelData[0]
            readonly property bool percent: key === "opacity"
            visible: (!Theme.isNestedElement(editor.target) || (!percent && key !== "radius"))
                && (editor.target !== "launcher" || ["opacity","radius","fontSize"].includes(key))
            Layout.fillWidth: true
            Layout.minimumHeight: 30
            DashMono {
                section: "settings"
                Layout.preferredWidth: 174
                text: field.modelData[1]
            }
            SettingSlider {
                id: slider
                Layout.fillWidth: true
                from: field.modelData[2]
                to: field.modelData[3]
                stepSize: field.percent ? 0.05 : 1
                value: {
                    switch (field.key) {
                    case "opacity": return Theme.opacityForSetting(editor.target);
                    default: return Theme[field.key + "For"](editor.target);
                    }
                }
                onEdited: v => {
                    if (!editor.global) Theme.setOverride(editor.target, field.key, v);
                    else Theme["setGlobal" + field.key[0].toUpperCase() + field.key.slice(1)](v);
                }
            }
            DashMono {
                section: "settings"
                Layout.preferredWidth: 78
                horizontalAlignment: Text.AlignRight
                text: field.percent ? Math.round(slider.value * 100) + "%" : slider.value + " px"
                color: Theme.textOnSurfaceVariant
            }
        }
    }
    SettingsSection { title: "Motion" }
    RowLayout {
        Layout.fillWidth: true
        DashMono { section: "settings"; text: "animations"; Layout.fillWidth: true }
        PanelSwitch {
            checked: Theme.animationsEnabled
            onToggled: {
                Theme.animationsEnabled = !Theme.animationsEnabled;
                Theme.saveAppearance();
            }
        }
    }
    RowLayout {
        enabled: Theme.animationsEnabled
        Layout.fillWidth: true
        DashMono { section: "settings"; text: "animation speed"; Layout.preferredWidth: 174 }
        SettingSlider {
            id: speed
            Layout.fillWidth: true
            from: 0.25; to: 2.5; stepSize: 0.05
            value: editor.global ? Theme.globalAnimationSpeed : Number(Theme.overrideFor(editor.target).animationSpeed ?? 1)
            onEdited: value => Theme.setAnimationSpeed(editor.target || "global", value)
        }
        DashMono {
            section: "settings"
            Layout.preferredWidth: 78
            horizontalAlignment: Text.AlignRight
            text: Math.round(speed.value * 100) + "%"
        }
    }
    DashRule {}
    DashCommand {
        section: "settings"
        text: editor.global ? "reset theme" : "use global style"
        onTriggered: {
            if (!editor.global) {
                const next = Object.assign({}, Theme.overrides);
                const style = Object.assign({}, Theme.overrideFor(editor.target));
                const keys = ["font","fontWeight","fontSize","radius","opacity","animationSpeed"];
                if (editor.target !== "launcher") keys.push("spacing","margin","padding");
                for (const key of keys) delete style[key];
                if (Object.keys(style).length) next[editor.target] = style;
                else delete next[editor.target];
                Theme.overrides = next;
                Theme.saveAppearance();
                return;
            }
            Theme.setGlobalRadius(16);
            Theme.globalOpacity = 1;
            Theme.globalFont = "Google Sans";
            Theme.globalFontSize = 13;
            Theme.globalFontWeight = 400;
            Theme.globalAnimationSpeed = 1;
            Theme.globalSpacing = 6;
            Theme.globalMargin = 6;
            Theme.globalPadding = 8;
            Theme.saveAppearance();
        }
    }
}
