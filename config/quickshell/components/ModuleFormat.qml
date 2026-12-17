import QtQuick
import QtQuick.Layouts
import "../services"

ColumnLayout {
    id: editor
    required property string moduleId
    readonly property var options: Theme.overrideFor(moduleId)
    readonly property var fields: {
        switch (moduleId) {
        case "clock":
            return [
                ["timeFormat", "time", ["HH:mm", "HH:mm:ss", "12h", "12h + sec"]],
                ["dateFormat", "date", ["day month", "off", "dd.mm.yyyy", "yyyy-mm-dd"]],
                ["timeFirst", "order", ["date first", "time first"]]
            ];
        case "workspaces":
            return [["hideLayout", "layout name", ["show", "hide"]]];
        case "network":
            return [["displayMode", "network", ["auto", "type", "wi-fi name", "signal %"]]];
        case "tray":
            return [["displayMode", "app labels", ["auto", "initials", "name"]]];
        default:
            return [["displayMode", "layout", ["icon first", "value first", "icon only", "value only"]]];
        }
    }
    spacing: 4

    Repeater {
        model: editor.fields
        delegate: RowLayout {
            id: field
            required property var modelData
            readonly property string key: modelData[0]
            readonly property bool combined: key === "displayMode" && !["network", "tray"].includes(editor.moduleId)
            Layout.fillWidth: true
            visible: key !== "timeFirst" || editor.options.dateFormat !== 1
            DashMono {
                section: "settings"
                text: field.modelData[1]
                Layout.preferredWidth: 102
            }
            ChoiceStrip {
                Layout.fillWidth: true
                choices: field.modelData[2]
                preserveCase: field.key === "timeFormat"
                selected: field.combined && !Theme.iconsFor(editor.moduleId) ? 3 : (editor.options[field.key] ?? 0)
                onPicked: i => {
                    if (field.combined) {
                        if (i === 3) {
                            Theme.setOverride(editor.moduleId, "icons", false);
                            return;
                        }
                        Theme.setModuleDisplay(editor.moduleId, i);
                    } else Theme.setOverride(editor.moduleId, field.key, i);
                }
            }
        }
    }
}
