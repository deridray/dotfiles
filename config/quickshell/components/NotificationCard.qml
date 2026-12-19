import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import "../services"

Rectangle {
    id: root

    required property var entry
    property bool isToast: false

    signal closeRequested()
    signal hoveredChanged(bool hovered)

    readonly property Notification notif: entry ? entry.notification : null
    readonly property int urgency: notif ? notif.urgency : NotificationUrgency.Normal
    readonly property bool isCritical: urgency === NotificationUrgency.Critical

    readonly property var hints: notif && notif.hints ? notif.hints : ({})
    readonly property bool hasProgress: hints.value !== undefined && !isNaN(Number(hints.value))
    readonly property real progressFraction: hasProgress ? Math.max(0.0, Math.min(1.0, Number(hints.value) / 100.0)) : 0.0

    readonly property string resolvedIcon: {
        if (!notif) return "";
        if (notif.image && notif.image !== "") return notif.image;
        if (notif.appIcon && notif.appIcon !== "") {
            const p = Quickshell.iconPath(notif.appIcon, true);
            if (p !== "") return p;
        }
        return "";
    }

    implicitHeight: mainCol.implicitHeight + 20
    radius: Theme.radiusFor("notifications")
    color: Theme.backgroundFor("notificationCenter", hover.hovered ? Theme.surfaceContainerHigh : Theme.surfaceContainer)
    border.width: 1
    border.color: Theme.backgroundFor(isToast ? "notifications" : "notificationCenter",
        isCritical ? Theme.error : (hover.hovered ? Theme.outline : Theme.outlineVariant))
    clip: true

    Behavior on color { ColorAnimation { duration: 120 } }
    Behavior on border.color { ColorAnimation { duration: 120 } }

    // Only promote an open action. Never invoke an unrelated first action.
    readonly property var actions: notif ? Array.from(notif.actions) : []
    function isOpenAction(action) {
        return action.identifier === "default" || /^(show|open)$/i.test(action.identifier)
            || /^(show|open)$/i.test((action.text || "").trim());
    }
    readonly property var openAction: actions.find(a => a.identifier === "default")
        ?? actions.find(isOpenAction) ?? null
    readonly property var buttons: actions.filter(a => !isOpenAction(a))

    function invokeAction(action, openMessage) {
        const toast = isToast ? root : null;
        // The sender can destroy the notification synchronously.
        action.invoke();
        if (toast) toast.closeRequested();
        else if (openMessage) NotifService.panelOpen = false;
    }

    // Behind the reply field and buttons so they keep their own click targets.
    MouseArea {
        anchors.fill: parent
        enabled: !!root.openAction && !slide.running && !wheelEnd.running
        cursorShape: Qt.PointingHandCursor
        onClicked: if (!drag.active && root.openAction) root.invokeAction(root.openAction, true)
    }

    // Left urgency stripe
    Rectangle {
        anchors {
            left: parent.left
            leftMargin: 4
            topMargin: 14
            bottomMargin: 14
            top: parent.top
            bottom: parent.bottom
        }
        width: 3
        radius: Theme.radiusFor("notifications")
        color: root.isCritical
            ? Theme.error
            : (root.urgency === NotificationUrgency.Low ? Theme.outline : Theme.primary)
    }

    // Keep layout positions and the toast entrance animation independent.
    transform: Translate { x: root.swipeOffset }
    property real swipeOffset: 0
    readonly property bool interacting: hover.hovered || drag.active || wheelEnd.running
    onInteractingChanged: hoveredChanged(interacting)

    HoverHandler { id: hover }

    function settleSwipe() {
        const dismiss = Math.abs(swipeOffset) >= Math.min(96, width * 0.28);
        slide.to = dismiss ? Math.sign(swipeOffset) * (width + 16) : 0;
        slide.restart();
    }

    NumberAnimation {
        id: slide
        target: root
        property: "swipeOffset"
        duration: 155
        easing.type: Easing.OutCubic
        onFinished: if (to !== 0) root.closeRequested()
    }

    DragHandler {
        id: drag
        target: null
        yAxis.enabled: false
        enabled: !slide.running && !wheelEnd.running
        onActiveTranslationChanged: if (active) root.swipeOffset = activeTranslation.x
        onActiveChanged: if (!active) root.settleSwipe()
    }

    // Touchpads generally deliver two-finger swipes as horizontal scroll.
    WheelHandler {
        target: null
        orientation: Qt.Horizontal
        enabled: !drag.active && !slide.running
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            const delta = event.pixelDelta.x || event.angleDelta.x / 3;
            if (!delta || Math.abs(delta) < Math.abs(event.pixelDelta.y || event.angleDelta.y / 3)) {
                event.accepted = false;
                return;
            }
            root.swipeOffset += delta;
            wheelEnd.restart();
        }
    }
    Timer { id: wheelEnd; interval: 110; onTriggered: root.settleSwipe() }

    ColumnLayout {
        id: mainCol
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            leftMargin: 13
            rightMargin: 10
            topMargin: 10
        }
        spacing: 6

        // Top metadata row
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Rectangle {
                visible: root.resolvedIcon !== ""
                implicitWidth: 28
                implicitHeight: 28
                radius: Theme.radiusFor("notifications")
                color: Theme.surfaceContainerHighest
                clip: true

                IconImage {
                    anchors.centerIn: parent
                    implicitSize: 22
                    source: root.resolvedIcon
                    asynchronous: true
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                RowLayout {
                    visible: Theme.headerVisible("notifications")
                    Layout.fillWidth: true
                    spacing: 6

                    Text {
                        Layout.fillWidth: true
                        text: (root.notif && root.notif.appName) ? root.notif.appName : "Notification"
                        elide: Text.ElideRight
                        font.family: Theme.fontFor("notifications")
                        font.pixelSize: Theme.px("notifications", 11)
                        font.weight: Math.max(Theme.fontWeightFor("notifications"), Font.DemiBold)
                        color: root.isCritical ? Theme.error : Theme.primary
                    }

                    Text {
                        text: root.entry ? root.entry.timeStr : ""
                        font.family: Theme.fontFor("notifications")
                        font.weight: Theme.fontWeightFor("notifications")
                        font.pixelSize: Theme.px("notifications", 10)
                        color: Theme.textOnSurfaceVariant
                    }
                }

                Text {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: root.notif ? root.notif.summary : ""
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    font.family: Theme.fontFor("notifications")
                    font.pixelSize: Theme.px("notifications", 16)
                    font.weight: Math.max(Theme.fontWeightFor("notifications"), Font.Bold)
                    color: Theme.textOnSurface
                }
            }

            Rectangle {
                implicitWidth: 22
                implicitHeight: 22
                radius: Theme.radiusFor("notifications")
                color: closeMouse.containsMouse ? Theme.errorContainer : "transparent"

                Behavior on color { ColorAnimation { duration: 100 } }

                Text {
                    anchors.centerIn: parent
                    text: "✕"
                    font.family: Theme.fontFor("notifications")
                    font.weight: Theme.fontWeightFor("notifications")
                    font.pixelSize: Theme.px("notifications", 11)
                    color: closeMouse.containsMouse ? Theme.error : Theme.textOnSurfaceVariant
                }

                MouseArea {
                    id: closeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.closeRequested()
                }
            }
        }

        // Body
        Text {
            Layout.fillWidth: true
            visible: text !== ""
            text: root.notif ? root.notif.body : ""
            textFormat: Text.StyledText
            wrapMode: Text.WordWrap
            maximumLineCount: root.isToast ? 4 : 6
            elide: Text.ElideRight
            font.family: Theme.fontFor("notifications")
            font.weight: Theme.fontWeightFor("notifications")
            font.pixelSize: Theme.px("notifications", 12)
            color: Theme.textOnSurfaceVariant
        }

        // Optional OSD progress bar (for volume/brightness hints)
        Rectangle {
            visible: root.hasProgress
            Layout.fillWidth: true
            implicitHeight: 5
            radius: height / 2
            color: Theme.surfaceContainerHighest

            Rectangle {
                width: Math.max(0, Math.min(parent.width, parent.width * root.progressFraction))
                height: parent.height
                radius: height / 2
                color: Theme.primary

                Behavior on width {
                    NumberAnimation { duration: 90; easing.type: Easing.OutCubic }
                }
            }
        }

        // Inline Reply (when supported by sender)
        RowLayout {
            visible: root.notif !== null && root.notif.hasInlineReply
            Layout.fillWidth: true
            spacing: 6

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 26
                radius: Theme.radiusFor("notifications")
                color: Theme.surface
                border.width: 1
                border.color: replyInput.activeFocus ? Theme.primary : Theme.outlineVariant

                TextInput {
                    id: replyInput
                    anchors {
                        fill: parent
                        leftMargin: 8
                        rightMargin: 8
                    }
                    verticalAlignment: TextInput.AlignVCenter
                    color: Theme.textOnSurface
                    font.family: Theme.fontFor("notifications")
                    font.weight: Theme.fontWeightFor("notifications")
                    font.pixelSize: Theme.px("notifications", 12)
                    clip: true

                    onAccepted: {
                        if (text.trim() !== "" && root.notif) {
                            root.notif.sendInlineReply(text.trim());
                            text = "";
                        }
                    }

                    Text {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        visible: parent.text === ""
                        text: (root.notif && root.notif.inlineReplyPlaceholder) ? root.notif.inlineReplyPlaceholder : "Reply..."
                        color: Theme.textOnSurfaceVariant
                        font.family: Theme.fontFor("notifications")
                        font.weight: Theme.fontWeightFor("notifications")
                        font.pixelSize: Theme.px("notifications", 12)
                        opacity: 0.7
                    }
                }
            }

            Rectangle {
                implicitWidth: sendLbl.implicitWidth + 14
                implicitHeight: 26
                radius: Theme.radiusFor("notifications")
                color: sendMouse.containsMouse ? Theme.primaryContainer : Theme.surfaceContainerHighest
                border.width: 1
                border.color: Theme.outlineVariant

                Text {
                    id: sendLbl
                    anchors.centerIn: parent
                    text: "Send"
                    font.family: Theme.fontFor("notifications")
                    font.pixelSize: Theme.px("notifications", 11)
                    font.weight: Theme.fontWeightFor("notifications")
                    color: Theme.primary
                }

                MouseArea {
                    id: sendMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (replyInput.text.trim() !== "" && root.notif) {
                            root.notif.sendInlineReply(replyInput.text.trim());
                            replyInput.text = "";
                        }
                    }
                }
            }
        }

        // Actions
        Flow {
            visible: root.buttons.length > 0
            Layout.fillWidth: true
            spacing: 6

            Repeater {
                model: root.buttons

                delegate: Rectangle {
                    required property var modelData
                    implicitWidth: actionLbl.implicitWidth + 16
                    implicitHeight: 24
                    radius: Theme.radiusFor("notifications")
                    color: actMouse.containsMouse ? Theme.primaryContainer : Theme.surfaceContainerHighest
                    border.width: 1
                    border.color: actMouse.containsMouse ? Theme.primary : Theme.outlineVariant

                    Behavior on color { ColorAnimation { duration: 110 } }
                    Behavior on border.color { ColorAnimation { duration: 110 } }

                    Text {
                        id: actionLbl
                        anchors.centerIn: parent
                        text: modelData.text || modelData.identifier
                        font.family: Theme.fontFor("notifications")
                        font.pixelSize: Theme.px("notifications", 11)
                        font.weight: Theme.fontWeightFor("notifications")
                        color: actMouse.containsMouse ? Theme.textOnPrimaryContainer : Theme.textOnSurface
                    }

                    MouseArea {
                        id: actMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.invokeAction(modelData, false)
                    }
                }
            }
        }
    }
}
