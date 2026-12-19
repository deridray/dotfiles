import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

Flow {
    id: opts
    required property string key
    required property var values
    property int fallback: 0
    Layout.fillWidth: true
    spacing: 12
    Repeater {
        model: opts.values
        delegate: DashCommand {
            required property int index
            required property string modelData
            readonly property bool selected: opts.key === "source" ? Recorder.source === modelData
                : (Recorder.options[opts.key] ?? opts.fallback) === index
            section:"settings"
            text:modelData
            color:selected ? Theme.primary : Theme.textOnSurfaceVariant
            font.bold:selected
            onTriggered: Theme.setOverride("recorder",opts.key,opts.key === "source" ? modelData : index)
        }
    }
}
