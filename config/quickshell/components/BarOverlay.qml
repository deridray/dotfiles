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
    signal previewEnded()
    property bool open: false
    property var hoverSource: null
    readonly property bool preview: !!hoverSource
    // Keep the same placement through clicks and the closing animation.
    onOpenChanged: {
        if (!open) {
            hoverSource = null;
            return;
        }
        if (!panel.attached) return;
        // A neighboring module can take over the same island mid-animation.
        // Hand off its progress without stacking two translucent backgrounds.
        const previous = Islands.panels.find(p => p && p !== panel && !p.toastStack && p.attached
            && p.barItem === panel.barItem && p.zone === panel.zone);
        if (previous) {
            panel.reveal = previous.reveal;
            previous.snap(false);
        }
    }

    // Keep the edge reachable even when the card replaces its source island.
    Item {
        id: previewArea
        visible: overlay.preview
        z: 101
        readonly property real gap: Math.max(0, (Theme.bottomBar
            ? overlay.height - overlay.panel.y - overlay.panel.height : overlay.panel.y)
            - (overlay.panel.replacesPill ? 0 : Theme.barHeight))
        x: overlay.panel.x
        y: overlay.panel.y - (Theme.bottomBar ? 0 : gap)
        width: overlay.panel.width
        height: overlay.panel.height + gap
        HoverHandler {
            id: inside
            blocking: false
            onHoveredChanged: if (hovered) overlay.reachedPanel = true
        }
    }
    // Attached panels leave the bar interactive, including after a click.
    Item {
        id: outsideBar
        width: overlay.width
        height: Math.max(0, overlay.height - Theme.barHeight)
        y: Theme.bottomBar ? 0 : Theme.barHeight
    }
    mask: Region {
        item: !overlay.open ? null : overlay.preview ? previewArea
            : overlay.panel.attached ? outsideBar : overlay.contentItem
    }
    MouseArea {
        parent: overlay.panel
        visible: overlay.panel.island && overlay.panel.replacesPill
        width: parent.width
        height: visible ? overlay.panel.inset : 0
        y: Theme.bottomBar ? parent.height - height : 0
        cursorShape: Qt.PointingHandCursor
        z: 90
        onClicked: overlay.dismissed()
    }
    Item {
        parent: overlay.panel
        anchors.fill: parent
        z: 100
        visible: overlay.preview
        // Observe the press before child controls accept it, without taking their grab.
        PointHandler {
            onActiveChanged: if (active) Qt.callLater(() => overlay.hoverSource = null)
        }
    }
    // The compositor can deliver the bar leave before the new layer's enter.
    // Coalesce that handoff only. Once inside the panel, exit immediately.
    property bool reachedPanel: false
    onPreviewChanged: reachedPanel = false
    readonly property bool pointerOutside: open && preview && !hoverSource.hovered && !inside.hovered
    Timer {
        interval: 32
        running: overlay.pointerOutside && !overlay.reachedPanel
        onTriggered: overlay.closeIfOutside()
    }
    onPointerOutsideChanged: if (pointerOutside && reachedPanel) Qt.callLater(closeIfOutside)
    function closeIfOutside(): void {
        if (pointerOutside) previewEnded();
    }

    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: layerName
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: !open ? WlrKeyboardFocus.None
        : preview ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.Exclusive

    readonly property real gap: Theme.barHeight + 6
    readonly property real availableHeight: Math.max(1, height - gap - 6)
    readonly property real panelX: {
        if (panel.island) return panel.islandX;
        const room = width - panel.width;
        const center = visible && anchorItem
            ? anchorItem.mapToItem(null, anchorItem.width / 2, 0).x : width;
        return Math.max(6, Math.min(room - 6, Math.round(center - panel.width / 2)));
    }
    readonly property real panelY: panel.island ? panel.islandY : Theme.bottomBar ? height - gap - panel.height : gap

    MouseArea {
        anchors.fill: parent
        z: -1
        acceptedButtons: Qt.AllButtons
        onPressed: mouse => {
            if (panel.attached && (Theme.bottomBar ? mouse.y >= height - Theme.barHeight : mouse.y < Theme.barHeight))
                return;
            if (mouse.x < panel.x || mouse.x >= panel.x + panel.width
                || mouse.y < panel.y || mouse.y >= panel.y + panel.height)
                overlay.dismissed();
        }
    }
}
