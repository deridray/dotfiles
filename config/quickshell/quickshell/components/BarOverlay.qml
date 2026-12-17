import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"

// Use a layer surface so Mango applies the same blur as the dashboard.
// The source bar spans the output, so scene x is already output-local.
PanelWindow {
    id: overlay
    required property string layerName
    required property Item panel
    property Item anchorItem: null
    signal dismissed()

    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: layerName
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    readonly property real gap: Theme.barHeight + 6
    readonly property real availableHeight: Math.max(1, height - gap - 6)
    readonly property real panelX: {
        const room = width - panel.width;
        const center = visible && anchorItem
            ? anchorItem.mapToItem(null, anchorItem.width / 2, 0).x : width;
        return Math.max(6, Math.min(room - 6, Math.round(center - panel.width / 2)));
    }
    readonly property real panelY: Theme.bottomBar ? height - gap - panel.height : gap

    MouseArea {
        anchors.fill: parent
        z: -1
        acceptedButtons: Qt.AllButtons
        onPressed: mouse => {
            if (mouse.x < overlay.panelX || mouse.x >= overlay.panelX + overlay.panel.width
                || mouse.y < overlay.panelY || mouse.y >= overlay.panelY + overlay.panel.height)
                overlay.dismissed();
        }
    }
}
