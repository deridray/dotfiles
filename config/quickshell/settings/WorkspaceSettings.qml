import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

ColumnLayout {
    spacing: 12
    SettingsSection { title: "Workspace markers" }
    RowLayout {
        Layout.fillWidth: true
        DashMono { section: "settings"; text: "workspaces"; Layout.preferredWidth: 138 }
        ChoiceStrip {
            Layout.fillWidth: true
            choices: ["numbers", "icons", "dots", "letters"]
            selected: Theme.workspaceMarker
            onPicked: i => Theme.setWorkspaceMarker(i)
        }
    }
    SettingsToggles { entries: [["workspaces","Show dots for open windows","windowDots"]] }
    RowLayout {
        Layout.fillWidth: true
        DashMono { section: "settings"; text: "workspace gap"; Layout.preferredWidth: 138 }
        SettingSlider {
            Layout.fillWidth: true
            from: 0
            to: 24
            value: Theme.spacingFor("workspaces")
            onEdited: v => Theme.setOverride("workspaces", "spacing", v)
        }
        DashMono {
            section: "settings"
            Layout.preferredWidth: 70
            horizontalAlignment: Text.AlignRight
            text: Theme.spacingFor("workspaces") + " px"
            color: Theme.textOnSurfaceVariant
        }
    }
}
