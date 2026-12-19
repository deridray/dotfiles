import QtQuick
import QtQuick.Layouts
import Quickshell
import "../services"

import "." as Panels

ColumnLayout {
    id: contentCol
    signal dismissRequested()
    spacing: 8

    Panels.ConsoleHeader {
        section: "notificationCenter"
        title: "notifications" + (NotifService.count ? " · " + NotifService.count : "")
        onDismissed: contentCol.dismissRequested()
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: 16
        DashMono {
            section: "notificationCenter"
            Layout.fillWidth: true
            text: (NotifService.dnd ? "󰂛" : "󰂜") + "  do not disturb"
        }
        DashCommand {
            section: "notificationCenter"
            visible: NotifService.count > 0
            text: "󰆴  clear all"
            onTriggered: NotifService.clearAll()
        }
        PanelSwitch {
            checked: NotifService.dnd
            onToggled: NotifService.toggleDnd()
        }
    }
    DashRule {}
    DashMono {
        section: "notificationCenter"
        Layout.fillWidth: true
        visible: NotifService.count === 0
        text: "no notifications"
        color: Theme.textOnSurfaceVariant
    }

    // Notification list
    ListView {
        id: history
        visible: count > 0
        Layout.fillWidth: true
        Layout.minimumHeight: 0
        implicitHeight: Math.min(460, contentHeight)
        clip: true
        spacing: 8
        boundsBehavior: Flickable.StopAtBounds
        model: contentCol.visible ? NotifService.history : null
        delegate: NotificationCard {
            required property var modelData
            width: history.width
            entry: modelData
            onCloseRequested: NotifService.dismissNotification(modelData.id)
        }
    }
}
