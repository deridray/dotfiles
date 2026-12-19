import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

ColumnLayout {
    Layout.fillWidth: true
    SettingsSection { title: "Visualizer"; subtitle: "Shared by the bar and dashboard" }
    RowLayout {
        Layout.fillWidth: true
        DashMono { section: "settings"; text: "Audio source"; Layout.preferredWidth: 164 }
        ChoiceStrip {
            Layout.fillWidth: true
            choices: ["Media session", "Desktop audio"]
            selected: Spectrum.desktop ? 1 : 0
            onPicked: index => Theme.setOverride("visualizer", "desktopAudio", index === 1)
        }
    }
    RowLayout {
        Layout.fillWidth: true
        DashMono { section: "settings"; text: "Hide when silent · Media session"; Layout.fillWidth: true }
        PanelSwitch {
            checked: Spectrum.hideMediaIdle
            onToggled: Theme.setOverride("visualizer", "hideMediaIdle", !Spectrum.hideMediaIdle)
        }
    }
    RowLayout {
        Layout.fillWidth: true
        DashMono { section: "settings"; text: "Hide when silent · Desktop audio"; Layout.fillWidth: true }
        PanelSwitch {
            checked: Spectrum.hideDesktopIdle
            onToggled: Theme.setOverride("visualizer", "hideDesktopIdle", !Spectrum.hideDesktopIdle)
        }
    }
}
