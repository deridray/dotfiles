import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

ColumnLayout {
    id: editor
    required property string selectedModule
    signal selected(string key)
    spacing: 12
    SettingsSection { title:"Choose a module" }
    Flow {
        Layout.fillWidth: true
        spacing: 12
        Repeater {
            model: Theme.barModuleCatalog.slice().sort((a,b) => a.label.localeCompare(b.label))
            delegate: DashCommand {
                required property var modelData
                section:"settings"
                text: modelData.label
                color: editor.selectedModule === modelData.id ? Theme.primary : Theme.textOnSurfaceVariant
                font.bold: editor.selectedModule === modelData.id
                onTriggered: editor.selected(modelData.id)
            }
        }
    }
    SettingsSection { visible: editor.selectedModule !== "visualizer"; title: Theme.barModuleLabel(editor.selectedModule) }
    VisualizerSettings { visible: editor.selectedModule === "visualizer" }
    RowLayout {
        visible: editor.selectedModule !== "visualizer"
        Layout.fillWidth: true
        DashMono { section:"settings"; text:"Show icons"; Layout.fillWidth:true }
        PanelSwitch {
            checked: Theme.iconsFor(editor.selectedModule)
            onToggled: Theme.setOverride(editor.selectedModule,"icons",!checked)
        }
    }
    Repeater {
        model: [editor.selectedModule]
        delegate: ColumnLayout {
            required property string modelData
            Layout.fillWidth: true
            ModuleFormat { moduleId: modelData }
            AppearanceEditor { target: modelData }
        }
    }
}
