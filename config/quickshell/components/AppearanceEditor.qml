import QtQuick
import QtQuick.Layouts
import "../services"

ColumnLayout {
    id: editor
    property string target: ""
    readonly property bool global: target === ""
    readonly property bool consoleFont: ["dashboard", "controlCenter", "settings", "launcher", "trayMenu", "powerMenu"].includes(target)
    readonly property string currentFont: consoleFont ? (Theme.overrideFor(target).font || Theme.monoFamily)
                                                       : Theme.fontFor(target)
    Layout.fillWidth: true
    spacing: 10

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

    Repeater {
        model: [
            ["fontSize", "font size", 9, 22],
            ["radius", "rounding", 0, 24],
            ["opacity", "background opacity", 0.3, 1],
            ["barHeight", "bar height", 24, 56],
            ["spacing", "spacing", 0, 24],
            ["margin", "outer margin", 0, 32],
            ["padding", "padding", 0, 24]
        ]
        delegate: RowLayout {
            id: field
            required property var modelData
            readonly property string key: modelData[0]
            readonly property bool percent: key === "opacity"
            visible: (key !== "barHeight" || editor.global) &&
                (!Theme.isNestedElement(editor.target) || (!percent && key !== "radius"))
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
                    case "barHeight": return Theme.globalBarHeight;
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
    DashRule {}
    DashCommand {
        section: "settings"
        text: editor.global ? "󰑓  reset defaults" : "󰑓  clear override"
        onTriggered: {
            if (!editor.global) {
                Theme.clearOverride(editor.target);
                return;
            }
            Theme.globalRadius = 16;
            Theme.globalOpacity = 1;
            Theme.globalFont = "Google Sans";
            Theme.globalFontSize = 13;
            Theme.globalBarHeight = 42;
            Theme.globalSpacing = 6;
            Theme.globalMargin = 6;
            Theme.globalPadding = 8;
            Theme.saveAppearance();
        }
    }
}
