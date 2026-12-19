import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

ColumnLayout {
    id: editor
    property string section: "settings"
    required property bool results
    spacing: 8

    ColumnLayout {
        Layout.fillWidth: true
        visible: !editor.results
        SettingsSection { title: "Position"; subtitle: "The launcher and clipboard share a position." }
        SettingsOptions { keys: ["launcherX","launcherY"] }
        SettingsToggles { entries: [["launcher","Launcher shortcuts"],["launcher","Apps and emoji tabs","showTabs"]] }
        SettingsSection { title: "Window size"; subtitle: "Choose a preset or set dimensions directly" }
        ChoiceStrip {
            Layout.fillWidth: true
            section: editor.section
            choices: ["standard", "compact", "wide"]
            selected: Theme.launcherPreset
            onPicked: i => Theme.setLayout("launcherSize", i)
        }
        Repeater {
            model: [
                ["width", "window width", 360, 1200, 10],
                ["rows", "visible rows", 2, 18, 1]
            ]
            delegate: sizingField
        }
    }
    ColumnLayout {
        Layout.fillWidth: true
        visible: editor.results
        SettingsSection { title: "App entries"; subtitle: "Icons and spacing between results" }
        Repeater {
            model: [
                ["iconSize", "icon size", 14, 40, 1],
                ["rowHeight", "row height", 26, 76, 1],
                ["rowGap", "between apps", 0, 24, 1],
                ["iconGap", "icon to text", 0, 32, 1],
                ["rowPadding", "row padding", 0, 36, 1]
            ]
            delegate: sizingField
        }
        SettingsSection { title: "Panel spacing"; subtitle: "Room around sections and the screen edge" }
        Repeater {
            model: [
                ["spacing", "section spacing", 0, 24, 1],
                ["padding", "panel padding", 2, 48, 2],
                ["margin", "screen margin", 0, 32, 1]
            ]
            delegate: sizingField
        }
    }
    Component {
        id: sizingField
        RowLayout {
            id: field
            required property var modelData
            readonly property string key: modelData[0]
            readonly property bool preset: key === "width" || key === "rows"
            Layout.fillWidth: true
            Layout.minimumHeight: 26
            spacing: 12
            DashMono {
                section: editor.section
                Layout.preferredWidth: Math.min(180, editor.width * 0.34)
                text: field.modelData[1]
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 10
            }
            SettingSlider {
                id: slider
                Layout.fillWidth: true
                from: field.modelData[2]
                to: field.modelData[3]
                stepSize: field.modelData[4]
                value: {
                    switch (field.key) {
                    case "width": return Theme.launcherWidth;
                    case "rows": return Theme.launcherRowCount;
                    case "iconSize": return Theme.launcherIconSize;
                    case "rowHeight": return Theme.launcherRowHeight;
                    case "rowGap": return Theme.launcherRowGap;
                    case "iconGap": return Theme.launcherIconGap;
                    case "rowPadding": return Theme.launcherRowPadding;
                    case "spacing": return Theme.spacingFor("launcher");
                    case "padding": return Theme.paddingFor("launcher") * 2;
                    default: return Theme.marginFor("launcher");
                    }
                }
                onEdited: v => Theme.setOverride("launcher", field.preset ? field.key + Theme.launcherPreset : field.key, field.key === "padding" ? v / 2 : v)
            }
            DashMono {
                section: editor.section
                Layout.preferredWidth: Math.max(72, font.pixelSize * 4.5)
                horizontalAlignment: Text.AlignRight
                text: slider.value + (field.key === "rows" ? "" : " px")
                color: Theme.textOnSurfaceVariant
            }
        }
    }
    DashRule {}
    DashCommand {
        section: editor.section
        text: "󰑓  reset launcher sizing"
        onTriggered: {
            const next = Object.assign({}, Theme.overrides);
            const launcher = Object.assign({}, Theme.launcherOptions);
            for (const key of ["width0", "width1", "width2", "rows0", "rows1", "rows2", "iconSize",
                    "rowHeight", "rowGap", "iconGap", "rowPadding", "spacing", "padding", "margin"])
                delete launcher[key];
            next.launcher = launcher;
            Theme.overrides = next;
            Theme.saveAppearance();
        }
    }
}
