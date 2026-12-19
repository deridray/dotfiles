import QtQuick
import "../services"

Item {
    id: cluster
    required property var output
    required property Component moduleDelegate
    readonly property alias rightZone: rightGroup
    readonly property bool joined: Theme.centerOnly
    readonly property real pillWidth: centerGroup.width
    readonly property real pillX: joined ? parent.width / 2 : x + centerGroup.x + centerGroup.width / 2
    readonly property real freeWidth: joined ? width
        : 2 * Math.max(0, Math.min(centerGroup.x + centerGroup.width / 2 - leftGroup.width,
            rightGroup.x - centerGroup.x - centerGroup.width / 2) - 8)
    readonly property real cover: Theme.dynamicIsland ? Islands.coverage(cluster) : 0
    function groupFor(zone) {
        return zone === "left" ? leftGroup : zone === "right" ? rightGroup : centerGroup;
    }
    function spaceFor(zone) {
        if (zone === "left") return centerGroup.x - 8;
        if (zone === "right") return width - centerGroup.x - centerGroup.width - 8;
        return freeWidth;
    }
    // Reserve equal space either side, even when one group changes width.
    readonly property real sideGap: 10
    readonly property real wing: Math.max(leftGroup.width, rightGroup.width) + sideGap
    readonly property real fullWidth: centerGroup.width + 2 * wing
    property bool expanded: false
    readonly property real stripWidth: viewport.width
    readonly property var attachments: Islands.panels.concat(Islands.toasts).filter(p => p && p.attached && p.barItem === cluster)
    readonly property bool heldOpen: joined && attachments.length > 0
    property real spread: joined && (expanded || heldOpen) && cover === 0 ? 1 : 0
    Behavior on spread {
        enabled: cluster.joined
        NumberAnimation {
            duration: Theme.animationMs(cluster.expanded ? 330 : 235, "bar")
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.2, 0.86, 0.23, 1, 1, 1]
        }
    }
    anchors.centerIn: parent
    width: Math.max(1, parent.width - 2 * Theme.marginFor("bar"))
    height: parent.height
    Component.onCompleted: Islands.bars = Islands.bars.concat([cluster])
    Component.onDestruction: Islands.bars = Islands.bars.filter(bar => bar !== cluster)
    onJoinedChanged: expanded = false
    onCoverChanged: if (cover > 0) expanded = false

    // The background extends inward from the strip on either screen edge.
    readonly property real backdropHeight: Math.max(0, (output?.height ?? height) - height)

    // One continuous translucent shape for Mango to blur. In single-line
    // mode the full-width strip already fills the first row.
    Item {
        x: -cluster.x
        y: Theme.bottomBar ? -cluster.backdropHeight : Theme.singleBar ? cluster.height : 0
        width: cluster.parent.width
        height: cluster.backdropHeight + (Theme.singleBar ? 0 : cluster.height)
        clip: Theme.singleBar
        Repeater {
            model: cluster.attachments
            delegate: Rectangle {
                required property var modelData
                readonly property var fill: modelData.islandSurface
                x: fill.x
                y: (Theme.bottomBar ? cluster.height - 1 - height : 1) - parent.y
                width: fill.width
                height: fill.height
                radius: fill.radius
                color: Theme.backgroundFor("bar", Theme.surface)
                border.color: Theme.backgroundFor("bar", Theme.outlineVariant)
            }
        }
    }
    Item {
        id: viewport
        anchors.centerIn: parent
        anchors.alignWhenCentered: !cluster.joined
        height: parent.height
        width: cluster.joined ? Math.min(cluster.width, centerGroup.width +
            (cluster.fullWidth - centerGroup.width) * cluster.spread) : cluster.width
        opacity: cluster.joined ? 1 - cluster.cover : 1
        HoverHandler {
            id: hover
            enabled: cluster.joined
            onHoveredChanged: {
                if (hovered) {
                    fold.stop();
                    cluster.expanded = true;
                } else fold.restart();
            }
        }
        Timer {
            id: fold
            interval: 170
            onTriggered: if (!hover.hovered) cluster.expanded = false
        }
        Rectangle {
            visible: cluster.joined && !cluster.heldOpen
            anchors.centerIn: parent
            width: parent.width
            height: parent.height - 2
            radius: height / 2
            color: Theme.backgroundFor("bar", Theme.surface)
            border.color: Theme.backgroundFor("bar", Theme.outlineVariant)
        }

        // If all modules cannot fit, keep their hit targets intact and allow panning.
        Flickable {
            id: strip
            anchors.fill: parent
            clip: cluster.joined
            contentHeight: height
            contentWidth: cluster.joined ? centerGroup.width + 2 * cluster.wing * cluster.spread : width
            interactive: cluster.joined && contentWidth > width + 1 && cluster.spread === 1
            boundsBehavior: Flickable.StopAtBounds
            onInteractiveChanged: {
                if (!interactive) cancelFlick();
                contentX = Math.max(0, (contentWidth - width) / 2);
            }
            onContentWidthChanged: if (cluster.joined && !dragging && !flicking)
                contentX = Math.max(0, (contentWidth - width) / 2)
            BarIsland {
                id: leftGroup
                moduleDelegate: cluster.moduleDelegate
                zone: "left"
                attached: cluster.attachments.some(p => p.zone === zone)
                x: cluster.joined ? centerGroup.x - width - cluster.sideGap * cluster.spread : 0
                opacity: cluster.joined ? cluster.spread : 1 - Islands.coverage(cluster, zone)
                enabled: !cluster.joined || cluster.spread > 0.65
            }
            BarIsland {
                id: centerGroup
                moduleDelegate: cluster.moduleDelegate
                zone: "center"
                attached: cluster.attachments.some(p => p.zone === zone)
                x: cluster.joined ? cluster.wing * cluster.spread
                    : Math.max(leftGroup.width + 6, Math.min((strip.width - width) / 2, strip.width - rightGroup.width - width - 6))
                opacity: cluster.joined ? 1 : 1 - cluster.cover
            }
            BarIsland {
                id: rightGroup
                moduleDelegate: cluster.moduleDelegate
                zone: "right"
                attached: cluster.attachments.some(p => p.zone === zone)
                x: cluster.joined ? centerGroup.x + centerGroup.width + cluster.sideGap * cluster.spread : strip.width - width
                opacity: cluster.joined ? cluster.spread : 1 - Islands.coverage(cluster, zone)
                enabled: leftGroup.enabled
            }
        }
    }
}
