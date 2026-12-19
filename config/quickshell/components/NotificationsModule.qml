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
        hovered: root.parent?.lineHovered ?? false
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
            visible: root.icons && !Theme.formatHasIcon("notifications")
            anchors.verticalCenter: parent.verticalCenter
            text: root.bellIcon
            font.family: Theme.monoFamily
            font.pixelSize: Theme.px("notifications", Theme.iconSizeFor("notifications"))
            color: root.panelOpen
                ? Theme.accentFor("notifications")
                : (NotifService.dnd
                    ? Theme.textOnSurfaceVariant
                    : (NotifService.hasNotifications ? Theme.accentFor("notifications") : Theme.textOnSurface))

            Behavior on color {
                ColorAnimation { duration: 140 }
            }
        }

        Text {
            visible: Theme.hasFormat("notifications") || !root.icons || (root.displayMode !== 2 && NotifService.count > 0)
            anchors.verticalCenter: parent.verticalCenter
            text: Theme.formatText("notifications", {
                count: NotifService.count,
                state: NotifService.dnd ? "dnd" : "active",
                icon: root.bellIcon
            }, !root.icons && NotifService.dnd ? "dnd " + NotifService.count : String(NotifService.count))
            width: Math.min(implicitWidth, Theme.maxWidthFor("notifications", 220))
            elide: Text.ElideRight
            font.family: Theme.formatHasIcon("notifications") ? Theme.monoFamily : Theme.fontFor("notifications")
            font.pixelSize: Theme.px("notifications", Theme.fontSize - 2)
            font.weight: Math.max(Theme.fontWeightFor("notifications"), Font.Bold)
            color: root.panelOpen
                ? Theme.accentFor("notifications")
                : (NotifService.dnd ? Theme.textOnSurfaceVariant : Theme.accentFor("notifications"))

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

        onPressed: root.parent.clearHighlight()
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
