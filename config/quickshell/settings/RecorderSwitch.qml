import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

RowLayout {
    id: toggle
    required property string key
    required property string label
    property bool fallback: false
    Layout.fillWidth: true
    Layout.minimumHeight: 30
    DashMono { section: "settings"; text:toggle.label; Layout.fillWidth:true }
    PanelSwitch {
        checked: Recorder.options[toggle.key] ?? toggle.fallback
        onToggled: Theme.setOverride("recorder",toggle.key,!checked)
    }
}
