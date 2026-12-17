import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: toastWin

    readonly property bool bottomEdge: Theme.layout.toastEdge === 1
    readonly property int edgeGap: (bottomEdge === Theme.bottomBar ? Theme.barHeight : 0) + 8
    anchors {
        top: !toastWin.bottomEdge
        bottom: toastWin.bottomEdge
        right: !Theme.layout.toastX
        left: Theme.layout.toastX === 1
    }

    margins {
        top: toastWin.bottomEdge ? 0 : toastWin.edgeGap
        bottom: toastWin.bottomEdge ? toastWin.edgeGap : 0
        right: 8
        left: 8
    }

    WlrLayershell.namespace: "quickshell-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore

    color: "transparent"
    visible: NotifService.activeToasts.length > 0 && !NotifService.panelOpen

    implicitWidth: 368
    implicitHeight: Math.max(1, toastsCol.implicitHeight)

    mask: Region {
        item: toastsCol
    }

    Column {
        id: toastsCol
        width: toastWin.implicitWidth
        spacing: 8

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
                        enterAnim.start();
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
                    color: Theme.backgroundFor("notifications", Theme.surface)
                    onCloseRequested: NotifService.closeToast(toastSlot.modelData.id)
                    onHoveredChanged: h => NotifService.setToastHovered(toastSlot.toastEntry, h)
                }
            }
        }
    }
}
