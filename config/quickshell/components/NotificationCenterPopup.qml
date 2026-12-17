import QtQuick
import QtQuick.Layouts
import Quickshell
import "../services"

import "." as Panels

Panels.BarOverlay {
    id: popup

    layerName: "quickshell-notification-center"
    panel: card
    property bool open: false
    signal closedByPopup()

    visible: open
    onDismissed: closedByPopup()
    onOpenChanged: {
        if (open) {
            card.enter();
            card.forceActiveFocus();
        }
    }

    PanelCard {
        id: card
        section: "notificationCenter"
        x: popup.panelX
        y: popup.panelY
        width: Math.min(400, parent.width - 12)
        implicitHeight: Math.min(540, popup.availableHeight, contentCol.implicitHeight + 24)
        focus: popup.open

        Keys.onEscapePressed: popup.closedByPopup()

        ColumnLayout {
            id: contentCol
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: 12
            }
            spacing: 10

            // Header
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    text: "Notifications"
                    font.family: Theme.fontFor("notificationCenter")
                    font.pixelSize: Theme.px("notificationCenter", 15)
                    font.weight: Font.Bold
                    color: Theme.textOnSurface
                }

                Rectangle {
                    visible: NotifService.count > 0
                    implicitWidth: Math.max(22, countLbl.implicitWidth + 12)
                    implicitHeight: 20
                    radius: Theme.radiusFor("notificationCenter")
                    color: Theme.primaryContainer
                    border.width: 1
                    border.color: Theme.primary

                    Text {
                        id: countLbl
                        anchors.centerIn: parent
                        text: NotifService.count
                        font.family: Theme.fontFor("notificationCenter")
                        font.pixelSize: Theme.px("notificationCenter", 10)
                        font.weight: Font.Bold
                        color: Theme.textOnPrimaryContainer
                    }
                }

                Item { Layout.fillWidth: true }

                // DND toggle
                Rectangle {
                    implicitWidth: dndRow.implicitWidth + 16
                    implicitHeight: 28
                    radius: Theme.radiusFor("notificationCenter")
                    color: NotifService.dnd
                        ? Theme.primaryContainer
                        : (dndMouse.containsMouse ? Theme.surfaceContainerHigh : Theme.surfaceContainer)
                    border.width: 1
                    border.color: NotifService.dnd ? Theme.primary : Theme.outlineVariant

                    Behavior on color { ColorAnimation { duration: 110 } }
                    Behavior on border.color { ColorAnimation { duration: 110 } }

                    Row {
                        id: dndRow
                        anchors.centerIn: parent
                        spacing: 5
                        scale: dndMouse.pressed ? 0.94 : 1.0
                        Behavior on scale { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: NotifService.dnd ? "󰂛" : "󰂜"
                            font.family: Theme.monoFamily
                            font.pixelSize: Theme.px("notificationCenter", 13)
                            color: NotifService.dnd ? Theme.textOnPrimaryContainer : Theme.primary
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "DND"
                            font.family: Theme.fontFor("notificationCenter")
                            font.pixelSize: Theme.px("notificationCenter", 11)
                            font.weight: Font.Medium
                            color: NotifService.dnd ? Theme.textOnPrimaryContainer : Theme.textOnSurface
                        }
                    }

                    MouseArea {
                        id: dndMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: NotifService.toggleDnd()
                    }
                }

                // Clear all
                Rectangle {
                    enabled: NotifService.count > 0
                    opacity: enabled ? 1.0 : 0.4
                    implicitWidth: clrLbl.implicitWidth + 16
                    implicitHeight: 28
                    radius: Theme.radiusFor("notificationCenter")
                    color: (clearMouse.containsMouse && enabled) ? Theme.errorContainer : Theme.surfaceContainer
                    border.width: 1
                    border.color: (clearMouse.containsMouse && enabled) ? Theme.error : Theme.outlineVariant

                    Behavior on color { ColorAnimation { duration: 110 } }
                    Behavior on border.color { ColorAnimation { duration: 110 } }

                    Text {
                        id: clrLbl
                        anchors.centerIn: parent
                        text: "Clear"
                        font.family: Theme.fontFor("notificationCenter")
                        font.pixelSize: Theme.px("notificationCenter", 11)
                        font.weight: Font.Medium
                        color: (clearMouse.containsMouse && parent.enabled) ? Theme.error : Theme.textOnSurface
                    }

                    MouseArea {
                        id: clearMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: parent.enabled
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: NotifService.clearAll()
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Theme.outlineVariant
            }

            // Empty state
            Item {
                visible: NotifService.count === 0
                Layout.fillWidth: true
                implicitHeight: 120

                Column {
                    anchors.centerIn: parent
                    spacing: 6

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: NotifService.dnd ? "󰂛" : "󰂜"
                        font.family: Theme.monoFamily
                        font.pixelSize: Theme.px("notificationCenter", 26)
                        color: Theme.outline
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: NotifService.dnd ? "Do Not Disturb is active" : "No notifications"
                        font.family: Theme.fontFor("notificationCenter")
                        font.pixelSize: Theme.px("notificationCenter", 12)
                        color: Theme.textOnSurfaceVariant
                    }
                }
            }

            // Notification list
            Flickable {
                visible: NotifService.count > 0
                Layout.fillWidth: true
                Layout.minimumHeight: 0
                implicitHeight: Math.min(460, listCol.implicitHeight)
                contentWidth: width
                contentHeight: listCol.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: listCol
                    width: parent.width
                    spacing: 8

                    Repeater {
                        model: NotifService.history

                        delegate: NotificationCard {
                            required property var modelData
                            width: listCol.width
                            entry: modelData
                            isToast: false
                            onCloseRequested: NotifService.dismissNotification(modelData.id)
                        }
                    }
                }
            }
        }
    }
}
