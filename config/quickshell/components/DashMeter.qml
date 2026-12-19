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
    property real minimumValue: 0
    property real maximumValue: 100
    property real stepSize: 1
    property string valueSuffix: "%"
    signal edited(real newValue)
    signal activated()
    Layout.fillWidth: true
    Layout.minimumHeight: 25
    spacing: 10

    DashMono {
        Layout.preferredWidth: font.pixelSize * 6.5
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
                width: parent.width * Math.max(0, Math.min(1,
                    (meter.value - meter.minimumValue) / Math.max(0.0001, meter.maximumValue - meter.minimumValue)))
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
                const raw = meter.minimumValue + (meter.maximumValue - meter.minimumValue)
                    * Math.max(0, Math.min(1, mx / Math.max(1, width)));
                meter.edited(meter.minimumValue + Math.round((raw - meter.minimumValue)
                    / Math.max(0.0001, meter.stepSize)) * meter.stepSize);
            }
            onPressed: mouse => updateValue(mouse.x)
            onPositionChanged: mouse => { if (pressed) updateValue(mouse.x); }
        }
    }

    DashMono {
        Layout.preferredWidth: font.pixelSize * 3.5
        horizontalAlignment: Text.AlignRight
        text: meter.value < 0 ? "--" : meter.valueSuffix === "×"
            ? Number(meter.value).toFixed(2) + "×" : Math.round(meter.value) + meter.valueSuffix
    }
    Item {
        Layout.preferredWidth: Theme.fontSizeFor("dashboard") * 8.5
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
