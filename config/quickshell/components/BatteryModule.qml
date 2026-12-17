import QtQuick
import Quickshell
import Quickshell.Services.UPower
import "../services"

Item {
    id: root
    readonly property bool icons: Theme.iconsFor("battery")
    readonly property int displayMode: Theme.overrideFor("battery").displayMode ?? 0

    property bool controlOpen: false
    signal openPowerControl()

    readonly property UPowerDevice battery: UPower.displayDevice
    readonly property bool hasBattery: battery !== null
        && battery.ready
        && battery.isPresent
        && (battery.isLaptopBattery || battery.type === UPowerDeviceType.Battery)

    readonly property int percent: {
        if (!hasBattery || isNaN(battery.percentage)) return 0;
        return battery.percentage <= 1.0
            ? Math.round(battery.percentage * 100)
            : Math.round(battery.percentage);
    }

    readonly property bool charging: hasBattery
        && (battery.state === UPowerDeviceState.Charging
            || battery.state === UPowerDeviceState.FullyCharged
            || battery.state === UPowerDeviceState.PendingCharge)

    readonly property bool isCritical: hasBattery && !charging && percent <= 15

    readonly property string batteryIcon: {
        if (charging) {
            if (battery.state === UPowerDeviceState.FullyCharged || percent >= 98) return "󰂅";
            return "󰂄";
        }
        if (percent >= 95) return "󰁹";
        if (percent >= 80) return "󰂁";
        if (percent >= 65) return "󰂀";
        if (percent >= 50) return "󰁾";
        if (percent >= 35) return "󰁽";
        if (percent >= 20) return "󰁼";
        if (percent >= 10) return "󰁻";
        return "󰂃";
    }

    visible: hasBattery
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    implicitWidth: row.implicitWidth + Theme.paddingFor("battery") * 2
    implicitHeight: Theme.barHeight - 8

    ModuleLine {
        hovered: mouseArea.containsMouse
        color: root.isCritical ? Theme.error : Theme.primary
    }

    Row {
        id: row
        layoutDirection: root.displayMode === 1 ? Qt.RightToLeft : Qt.LeftToRight
        anchors.centerIn: parent
        spacing: Theme.spacingFor("battery")
        scale: mouseArea.pressed ? 0.93 : 1.0

        Behavior on scale {
            NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
        }

        Text {
            visible: root.icons
            anchors.verticalCenter: parent.verticalCenter
            text: root.batteryIcon
            font.family: Theme.monoFamily
            font.pixelSize: Theme.px("battery", Theme.iconSize)
            color: root.isCritical
                ? Theme.error
                : (root.controlOpen
                    ? Theme.primary
                    : (root.charging ? Theme.tertiary : Theme.primary))

            Behavior on color {
                ColorAnimation { duration: 140 }
            }
        }

        Text {
            visible: !root.icons || root.displayMode !== 2
            anchors.verticalCenter: parent.verticalCenter
            text: root.percent + "%"
            font.family: Theme.fontFor("battery")
            font.pixelSize: Theme.px("battery", Theme.fontSize - 1)
            font.weight: Font.Medium
            color: root.isCritical
                ? Theme.error
                : (root.controlOpen ? Theme.primary : Theme.textOnSurface)

            Behavior on color {
                ColorAnimation { duration: 140 }
            }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.openPowerControl()
    }
}
