import QtQuick
import "../services"

Item {
    id: root
    readonly property bool icons: Theme.iconsFor("notifications")
    readonly property int displayMode: Theme.overrideFor("notifications").displayMode ?? 0

    property bool panelOpen: false
    signal toggleRequested()

    readonly property string bellIcon: {
        if (NotifService.dnd) {
            return NotifService.hasNotifications ? "󰂛" : "󰪑";
        }
        if (NotifService.inhibited) {
            return NotifService.hasNotifications ? "󰅸" : "󰂜";
        }
        return NotifService.hasNotifications ? "󱅫" : "󰂜";
    }

    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    implicitWidth: row.implicitWidth + Theme.paddingFor("notifications") * 2
    implicitHeight: Theme.barHeight - 8

    ModuleLine {
        hovered: mouseArea.containsMouse
    }

    Row {
        id: row
        layoutDirection: root.displayMode === 1 ? Qt.RightToLeft : Qt.LeftToRight
        anchors.centerIn: parent
        spacing: Theme.spacingFor("notifications")
        scale: mouseArea.pressed ? 0.92 : 1.0

        Behavior on scale {
            NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
        }

        Text {
            visible: root.icons
            anchors.verticalCenter: parent.verticalCenter
            text: root.bellIcon
            font.family: Theme.monoFamily
            font.pixelSize: Theme.px("notifications", Theme.iconSize)
            color: root.panelOpen
                ? Theme.primary
                : (NotifService.dnd
                    ? Theme.textOnSurfaceVariant
                    : (NotifService.hasNotifications ? Theme.primary : Theme.textOnSurface))

            Behavior on color {
                ColorAnimation { duration: 140 }
            }
        }

        Text {
            visible: !root.icons || (root.displayMode !== 2 && NotifService.count > 0)
            anchors.verticalCenter: parent.verticalCenter
            text: !root.icons && NotifService.dnd ? "dnd " + NotifService.count : NotifService.count
            font.family: Theme.fontFor("notifications")
            font.pixelSize: Theme.px("notifications", Theme.fontSize - 2)
            font.weight: Font.Bold
            color: root.panelOpen
                ? Theme.primary
                : (NotifService.dnd ? Theme.textOnSurfaceVariant : Theme.primary)

            Behavior on color {
                ColorAnimation { duration: 140 }
            }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor

        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                NotifService.toggleDnd();
            } else if (mouse.button === Qt.MiddleButton) {
                NotifService.clearAll();
            } else {
                root.toggleRequested();
            }
        }
    }
}
