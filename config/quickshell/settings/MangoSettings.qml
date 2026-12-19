import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../services"
import "../components"

ColumnLayout {
    id: root
    required property string mangoPage
    spacing: 10
    DashMono { visible: !!MangoConfig.error; color: Theme.error; text: MangoConfig.error }
    SettingsSection {
        title: root.mangoPage === "windows" ? "Window appearance" : root.mangoPage === "effects" ? "Blur, shadows and motion" : "Window rules"
    }
    Loader {
        Layout.fillWidth: true
        sourceComponent: root.mangoPage === "rules" ? mangoRulesPage : mangoAppearancePage
    }

    Component {
        id: mangoAppearancePage
        ColumnLayout {
            enabled: MangoConfig.ready
            spacing: 8
            RowLayout {
                visible: root.mangoPage === "effects"
                Layout.fillWidth: true
                DashMono { text: "Sync QuickShell animations with Mango"; Layout.fillWidth: true }
                PanelSwitch {
                    checked: Theme.animationsFollowMango
                    onToggled: {
                        Theme.animationsFollowMango = !Theme.animationsFollowMango;
                        Theme.saveAppearance();
                    }
                }
            }
            DashMono {
                visible: root.mangoPage === "effects" && Theme.animationsFollowMango
                text: "QuickShell animations follow Mango's animations setting."
                color: Theme.textOnSurfaceVariant
            }
            Repeater {
                model: [
                    ["blur", "Blur", 0, 1, 1, true],
                    ["blur_layer", "Layer blur", 0, 1, 1, true],
                    ["focused_opacity", "Focused opacity", 0.1, 1, 0.05, false],
                    ["unfocused_opacity", "Unfocused opacity", 0.1, 1, 0.05, false],
                    ["border_radius", "Corner radius", 0, 32, 1, false],
                    ["shadows", "Shadows", 0, 1, 1, true],
                    ["layer_shadows", "Layer shadows", 0, 1, 1, true],
                    ["animations", "Animations", 0, 1, 1, true],
                    ["layer_animations", "Layer animations", 0, 1, 1, true],
                    ["animation_duration_open", "Open duration", 0, 1000, 10, false],
                    ["animation_duration_close", "Close duration", 0, 1000, 10, false]
                ].filter(row => ["focused_opacity","unfocused_opacity","border_radius"].includes(row[0]) === (root.mangoPage === "windows"))
                delegate: RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    DashMono { Layout.preferredWidth: 180; text: modelData[1].toLowerCase() }
                    Item { visible: modelData[5]; Layout.fillWidth: true }
                    PanelSwitch {
                        visible: modelData[5]
                        checked: !!Number(MangoConfig.values[modelData[0]])
                        onToggled: MangoConfig.setValue(modelData[0], checked ? 0 : 1)
                    }
                    SettingSlider {
                        visible: !modelData[5]
                        Layout.fillWidth: true
                        from: modelData[2]; to: modelData[3]; stepSize: modelData[4]
                        value: Number(MangoConfig.values[modelData[0]] ?? modelData[2])
                        onEdited: v => MangoConfig.setValue(modelData[0], v)
                    }
                    DashMono {
                        visible: !modelData[5]
                        text: Number(MangoConfig.values[modelData[0]] ?? modelData[2]).toFixed(modelData[4] < 1 ? 2 : 0) + (modelData[0].includes("duration") ? " ms" : "")
                    }
                }
            }
            RowLayout {
                visible: root.mangoPage === "windows"
                DashMono { text: "Sync rounding with QuickShell"; Layout.fillWidth: true }
                ChoiceStrip {
                    Layout.preferredWidth: 130
                    choices: ["off", "on"]
                    selected: Theme.mangoRadiusSync ? 1 : 0
                    onPicked: index => {
                        Theme.mangoRadiusSync = index === 1;
                        if (Theme.mangoRadiusSync)
                            Theme.globalRadius = Number(MangoConfig.values.border_radius ?? Theme.globalRadius);
                        Theme.saveAppearance();
                    }
                }
            }
            DashMono { text: "Mango reloads this file automatically."; color: Theme.textOnSurfaceVariant }
        }
    }

    Component {
        id: mangoRulesPage
        ColumnLayout {
            spacing: 8
            DashMono { text: "windowrules.toml"; color: Theme.textOnSurfaceVariant }
            TextEdit {
                id: rulesEditor
                Layout.fillWidth: true
                Layout.preferredHeight: Math.max(160, contentHeight + 12)
                enabled: rules.loaded
                clip: true
                textFormat: TextEdit.PlainText
                FileView {
                    id: rules
                    path: MangoConfig.directory + "windowrules.toml"
                    onLoaded: rulesEditor.text = text()
                    onSaveFailed: MangoConfig.error = "Could not save window rules"
                }
                color: Theme.textOnSurface
                font.family: Theme.monoFamily
                font.pixelSize: 12
                wrapMode: TextEdit.Wrap
                selectByMouse: true
            }
            DashCommand {
                text: "save window rules"
                enabled: rules.loaded && rulesEditor.text.trim().length > 0
                onTriggered: rules.setText(rulesEditor.text)
            }
        }
    }

}
