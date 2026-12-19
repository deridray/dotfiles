import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

ColumnLayout {
    spacing: 12
    SettingsSection { title: "Selection" }
    SettingsToggles { entries:[["screenshot","Mode toolbar"]] }
    RowLayout {
        Layout.fillWidth: true
        DashMono { section: "settings"; text: "Freeze screen during selection"; Layout.fillWidth: true }
        PanelSwitch {
            checked: Theme.screenshotFreeze
            onToggled: {
                Theme.screenshotFreeze = !checked;
                Theme.saveAppearance();
            }
        }
    }
    SettingsSection { title: "After capture" }
    Repeater {
        model: [["screenshotAction", "Area / window"], ["fullscreenAction", "Print Screen"]]
        delegate: RowLayout {
            required property var modelData
            Layout.fillWidth: true
            DashMono { section: "settings"; text: modelData[1]; Layout.preferredWidth: 140 }
            ChoiceStrip {
                Layout.fillWidth: true
                choices: Theme.screenshotActions
                selected: Theme[modelData[0]]
                onPicked: index => {
                    Theme[modelData[0]] = index;
                    Theme.saveAppearance();
                }
            }
        }
    }
}
