import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

RowLayout {
    id: pick
    required property string key
    required property string label
    required property var values
    property int fallback: 0
    Layout.fillWidth: true
    DashMono { section: "settings"; text:pick.label; Layout.preferredWidth:155 }
    ChoiceStrip {
        Layout.fillWidth: true
        choices: pick.values
        selected: Recorder.options[pick.key] ?? pick.fallback
        onPicked: i => Theme.setOverride("recorder",pick.key,i)
    }
}
