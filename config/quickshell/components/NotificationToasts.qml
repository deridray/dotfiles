import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: toastWin

    // Leave the bar interactive and keep new toasts clear of an open panel.
    readonly property bool fromIsland: Theme.islandFor("notifications") && !Islands.panels.some(p => p && !p.toastStack && p.output === screen)
    readonly property bool bottomEdge: fromIsland ? Theme.bottomBar : Theme.layout.toastEdge === 1
    readonly property int edgeGap: fromIsland ? 0 : (bottomEdge === Theme.bottomBar ? Theme.barHeight : 0) + 8
    anchors {
        top: !toastWin.bottomEdge
        bottom: toastWin.bottomEdge
        right: fromIsland || !Theme.layout.toastX
        left: fromIsland || Theme.layout.toastX === 1
    }

    margins {
        top: toastWin.bottomEdge ? 0 : toastWin.edgeGap
        bottom: toastWin.bottomEdge ? toastWin.edgeGap : 0
        right: fromIsland ? 0 : 8
        left: fromIsland ? 0 : 8
    }

    WlrLayershell.namespace: "quickshell-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore

    color: "transparent"
    readonly property bool showing: NotifService.activeToasts.length > 0 && !NotifService.panelOpen
    visible: showing || (fromIsland && !NotifService.panelOpen && stack.reveal > 0)
    function updateStack() {
        if (!fromIsland || NotifService.panelOpen) stack.snap(showing);
        else if (showing) stack.enter();
        else stack.leave();
    }
    onShowingChanged: Qt.callLater(updateStack)
    onFromIslandChanged: Qt.callLater(updateStack)
    Component.onCompleted: updateStack()

    implicitWidth: 368
    implicitHeight: stack.height + (fromIsland ? stack.insetFromEdge : 0)

    mask: Region { item: toastsCol }

    PanelCard {
        id: stack
        section: "notifications"
        toastStack: true
        keepBar: toastWin.fromIsland
        x: island ? islandX : 0
        sourceModule: "notifications"
        output: toastWin.fromIsland ? toastWin.screen : null
        width: Math.min(368, toastWin.width)
        y: island && !toastWin.bottomEdge ? insetFromEdge : 0
        property real lastHeight: 1
        height: toastsCol.implicitHeight || lastHeight

        Column {
            id: toastsCol
            width: stack.width
            spacing: 8
            onImplicitHeightChanged: if (implicitHeight > 0) stack.lastHeight = implicitHeight

            Repeater {
                model: NotifService.activeToasts

                delegate: Item {
                    id: toastSlot
                    required property var modelData

                    width: toastsCol.width
                    implicitHeight: card.implicitHeight

                    property real slideX: 0
                    property real fadeOpacity: 1
                    property var toastEntry

                    Component.onCompleted: {
                        toastEntry = NotifService.activeToasts.find(item => item.id === modelData.id);
                        if (toastEntry && !toastEntry.presented) {
                            toastEntry.presented = true;
                            if (!toastWin.fromIsland) enterAnim.start();
                        }
                    }
                    Component.onDestruction: NotifService.setToastHovered(toastEntry, false)

                    ParallelAnimation {
                        id: enterAnim
                        NumberAnimation {
                            target: toastSlot
                            property: "slideX"
                            from: Theme.layout.toastX === 1 ? -28 : 28
                            to: 0
                            duration: 180
                            easing.type: Easing.OutCubic
                        }
                        NumberAnimation {
                            target: toastSlot
                            property: "fadeOpacity"
                            from: 0.0
                            to: 1.0
                            duration: 150
                            easing.type: Easing.OutCubic
                        }
                    }

                    NotificationCard {
                        id: card
                        x: toastSlot.slideX
                        width: parent.width
                        opacity: toastSlot.fadeOpacity
                        entry: toastSlot.modelData
                        isToast: true
                        color: stack.attached ? "transparent" : Theme.backgroundFor("notifications", Theme.surface)
                        border.width: stack.attached ? 0 : 1
                        onCloseRequested: NotifService.closeToast(toastSlot.modelData.id)
                        onHoveredChanged: h => NotifService.setToastHovered(toastSlot.toastEntry, h)
                    }
                }
            }
        }
    }
}
