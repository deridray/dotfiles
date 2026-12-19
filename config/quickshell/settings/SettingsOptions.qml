import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

// Layout choices use stored indices. Some lock settings put "On" first.
ColumnLayout {
    id: group
    required property var keys
    Layout.fillWidth: true
    spacing: 9
    Repeater {
        model: group.keys
        delegate: RowLayout {
            id: row
            required property string modelData
            readonly property var option: Theme.layoutOptions.concat(Theme.hoverOptions, Theme.lockOptions).find(o => o.key === modelData)
            readonly property int value: Theme.layout[modelData] ?? 0
            readonly property int onIndex: option.choices.indexOf("On")
            Layout.fillWidth: true
            Layout.minimumHeight: 30
            DashMono {
                section: "settings"
                Layout.fillWidth: row.onIndex >= 0
                Layout.preferredWidth: 180
                text: ({dashboardX:"Horizontal alignment",toastX:"Horizontal alignment",settingsX:"Horizontal alignment",lockStats:"CPU and memory"})[row.modelData] || row.option.label
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 10
            }
            PanelSwitch {
                visible: row.onIndex >= 0
                checked: row.value === row.onIndex
                onToggled: Theme.setLayout(row.modelData, 1 - row.value)
            }
            ChoiceStrip {
                visible: row.onIndex < 0
                Layout.fillWidth: true
                choices: row.option.choices
                selected: row.value
                onPicked: index => Theme.setLayout(row.modelData, index)
            }
        }
    }
}
