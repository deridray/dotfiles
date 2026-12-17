import QtQuick
import QtQuick.Layouts
import "../services"

RowLayout {
    id: header
    required property string section
    required property string title
    signal dismissed()
    Layout.fillWidth: true
    DashMono {
        section: header.section
        text: "> " + header.title
        font.bold: true
        color: Theme.primary
        Layout.fillWidth: true
    }
    DashCommand {
        section: header.section
        text: "[esc] close"
        onTriggered: header.dismissed()
    }
}
