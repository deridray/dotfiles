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
    SettingsSection { title:"Media" }
    SettingsToggles { entries:[
        ["dashboard","Media player","showMedia"],["dashboard","Audio visualizer","showVisualizer"]] }
    SettingsSection { title:"Quick actions"; subtitle:"Choose actions and arrange them in your dashboard." }
    RowLayout {
        Layout.fillWidth:true
        DashMono { section:"settings"; text:"Show quick actions"; Layout.fillWidth:true }
        PanelSwitch {
            checked:Theme.overrideFor("dashboard").showQuickActions !== false
            onToggled:Theme.setOverride("dashboard","showQuickActions",!checked)
        }
    }
    Flow {
        Layout.fillWidth:true
        spacing:8
        Repeater {
            model:[
                ["dnd","󰂛","dnd"], ["caffeine","","caffeine"],
                ["recorder","","record"], ["settings","","settings"],
                ["lock","","lock"], ["power","","power"]
            ]
            delegate: DashCommand {
                required property var modelData
                readonly property bool chosen: Theme.overrideFor("dashboard").quickActions?.[modelData[0]] !== false
                section:"dashboard"
                text:modelData[1] + "  " + modelData[2]
                color:chosen ? Theme.primary : Theme.textOnSurfaceVariant
                font.bold:chosen
                onTriggered: {
                    const actions=Object.assign({},Theme.overrideFor("dashboard").quickActions ?? {})
                    actions[modelData[0]]=!chosen
                    Theme.setOverride("dashboard","quickActions",actions)
                }
            }
        }
    }
    RowLayout {
        Layout.fillWidth:true
        visible:Theme.overrideFor("dashboard").showQuickActions !== false
        DashMono { section:"settings"; text:"Icons only"; Layout.fillWidth:true }
        PanelSwitch {
            checked:Theme.overrideFor("dashboard").quickActionIconsOnly === true
            onToggled:Theme.setOverride("dashboard","quickActionIconsOnly",!checked)
        }
    }
    VisualizerSettings {}
}
