import QtQuick
import QtQuick.Layouts
import "../services"

RowLayout {
    id: meter
    required property string label
    required property real value
    property string detail: ""
    property string action: ""
    property bool editable: false
    property color accent: Theme.primary
    signal edited(int pct)
    signal activated()
    Layout.fillWidth: true
    Layout.minimumHeight: 25
    spacing: 10

    DashMono {
        Layout.preferredWidth: font.pixelSize * 4.1
        text: meter.label
    }

    Item {
        Layout.fillWidth: true
        Layout.preferredHeight: 24
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: drag.containsMouse ? 9 : 6
            radius: meter.editable ? height / 2 : 0
            color: Theme.surfaceContainerHighest
            Behavior on height { NumberAnimation { duration: 100 } }
            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, meter.value / 100))
                height: parent.height
                radius: parent.radius
                color: meter.accent
                Behavior on width {
                    enabled: !drag.pressed
                    NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
                }
                Rectangle {
                    visible: meter.editable
                    anchors.verticalCenter: parent.verticalCenter
                    x: parent.width - width / 2
                    width: 12
                    height: 12
                    radius: 6
                    color: meter.accent
                }
            }
        }
        MouseArea {
            id: drag
            anchors.fill: parent
            enabled: meter.editable
            hoverEnabled: enabled
            cursorShape: Qt.PointingHandCursor
            function updateValue(mx: real): void {
                meter.edited(Math.round(100 * Math.max(0, Math.min(1, mx / Math.max(1, width)))));
            }
            onPressed: mouse => updateValue(mouse.x)
            onPositionChanged: mouse => { if (pressed) updateValue(mouse.x); }
        }
    }

    DashMono {
        Layout.preferredWidth: font.pixelSize * 3
        horizontalAlignment: Text.AlignRight
        text: meter.value < 0 ? "--" : Math.round(meter.value) + "%"
    }
    Item {
        Layout.preferredWidth: Theme.fontSizeFor("dashboard") * 12.5
        Layout.preferredHeight: 26
        DashMono {
            anchors.fill: parent
            visible: !meter.action
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignRight
            text: meter.detail
            color: Theme.textOnSurfaceVariant
        }
        DashCommand {
            anchors.right: parent.right
            height: parent.height
            visible: !!meter.action
            text: meter.action
            onTriggered: meter.activated()
        }
    }
}
