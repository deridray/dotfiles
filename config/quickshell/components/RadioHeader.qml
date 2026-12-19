import QtQuick
import QtQuick.Layouts
import "../services"

RowLayout {
    id: radio
    property bool available: true
    required property string label
    required property bool powered
    required property bool scanning
    signal scan()
    signal toggle()
    Layout.fillWidth: true
    spacing: 16

    DashMono {
        section: "controlCenter"
        Layout.fillWidth: true
        text: radio.label
    }
    DashCommand {
        section: "controlCenter"
        visible: radio.available && radio.powered
        glyph: radio.scanning ? "" : ""
        text: radio.scanning ? "stop scan" : "scan"
        onTriggered: radio.scan()
    }
    PanelSwitch {
        visible: radio.available
        checked: radio.powered
        onToggled: radio.toggle()
    }
}
