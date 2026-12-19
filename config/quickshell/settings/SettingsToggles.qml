import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

ColumnLayout {
    id: group
    required property var entries
    Layout.fillWidth: true
    spacing: 8
    Repeater {
        model: group.entries
        delegate: RowLayout {
            required property var modelData
            Layout.fillWidth: true
            Layout.minimumHeight: 30
            DashMono { section: "settings"; text: modelData[1]; Layout.fillWidth: true }
            PanelSwitch {
                checked: Theme.overrideFor(modelData[0])[modelData[2] || "showHeader"] !== false
                onToggled: Theme.setOverride(modelData[0], modelData[2] || "showHeader", !checked)
            }
        }
    }
}
