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
        text: radio.scanning ? "stop scan" : "󰑓  scan"
        onTriggered: radio.scan()
    }
    Rectangle {
        visible: radio.available
        implicitWidth: 40
        implicitHeight: 22
        radius: height / 2
        color: radio.powered ? Theme.primary : Theme.surfaceContainerHighest
        Behavior on color { ColorAnimation { duration: 120 } }
        Rectangle {
            x: radio.powered ? 21 : 3
            y: 3
            width: 16
            height: 16
            radius: 8
            color: radio.powered ? Theme.textOnPrimary : Theme.outline
            Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: radio.toggle()
        }
    }
}
