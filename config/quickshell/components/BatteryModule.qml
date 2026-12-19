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

    readonly property string batteryIcon: Theme.batteryGlyph(percent, battery?.state)

    visible: hasBattery
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    implicitWidth: row.implicitWidth + Theme.paddingFor("battery") * 2
    implicitHeight: Theme.barHeight - 8

    ModuleLine {
        hovered: root.parent?.lineHovered ?? false
        color: root.isCritical ? Theme.error : Theme.accentFor("battery")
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
            visible: root.icons && !Theme.formatHasIcon("battery")
            anchors.verticalCenter: parent.verticalCenter
            text: root.batteryIcon
            width: Math.ceil(font.pixelSize * 1.25)
            horizontalAlignment: Text.AlignHCenter
            font.family: Theme.barIconFamily
            font.pixelSize: Theme.px("battery", Theme.iconSizeFor("battery"))
            color: root.isCritical
                ? Theme.error
                : (root.controlOpen
                    ? Theme.accentFor("battery")
                    : (root.charging ? Theme.tertiary : Theme.accentFor("battery")))

            Behavior on color {
                ColorAnimation { duration: 140 }
            }
        }

        Text {
            visible: Theme.hasFormat("battery") || !root.icons || root.displayMode !== 2
            anchors.verticalCenter: parent.verticalCenter
            text: Theme.formatText("battery", {
                value: root.percent,
                percent: root.percent,
                state: root.charging ? "charging" : "discharging",
                icon: root.batteryIcon
            }, root.percent + "%")
            width: Math.min(implicitWidth, Theme.maxWidthFor("battery", 220))
            elide: Text.ElideRight
            font.family: Theme.formatHasIcon("battery") ? Theme.monoFamily : Theme.fontFor("battery")
            font.pixelSize: Theme.px("battery", Theme.fontSize - 1)
            font.weight: Theme.fontWeightFor("battery")
            color: root.isCritical
                ? Theme.error
                : (root.controlOpen ? Theme.accentFor("battery") : Theme.textOnSurface)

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
        onPressed: root.parent.clearHighlight()
        onClicked: root.openPowerControl()
    }
}
