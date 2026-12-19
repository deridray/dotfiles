import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

ColumnLayout {
    spacing: 7
    SettingsSection { title:"Position" }
    SettingsOptions { keys:["dashboardX"] }
    SettingsSection { title:"System readings" }
    SettingsToggles { entries:[
        ["dashboard","Date and time","showDate"],["dashboard","CPU","showCpu"],
        ["dashboard","Memory","showRam"],["dashboard","GPU","showGpu"]] }
    SettingsSection { title:"Device controls" }
    SettingsToggles { entries:[
        ["dashboard","Volume","showVolume"],["dashboard","Brightness","showBrightness"],
        ["dashboard","Gamma","showGamma"],["dashboard","Power profile","showProfile"]] }
    SettingsSection { title:"Media and actions" }
    SettingsToggles { entries:[
        ["dashboard","Media player","showMedia"],["dashboard","Audio visualizer","showVisualizer"],
        ["dashboard","Quick actions","showQuickActions"]] }
    RowLayout {
        Layout.fillWidth: true
        Layout.minimumHeight: 30
        visible: Theme.overrideFor("dashboard").showQuickActions !== false
        DashMono { section: "settings"; text: "Quick actions · icons only"; Layout.fillWidth: true }
        PanelSwitch {
            checked: Theme.overrideFor("dashboard").quickActionIconsOnly === true
            onToggled: Theme.setOverride("dashboard", "quickActionIconsOnly", !checked)
        }
    }
    VisualizerSettings {}
}
