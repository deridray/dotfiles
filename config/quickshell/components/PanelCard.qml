import QtQuick
import "../services"

Item {
    id: panel
    default property alias contents: body.data
    required property string section
    property var output: null
    property bool keepBar: false
    property bool toastStack: false
    property bool compactMotion: false
    property bool centeredMotion: false
    property real reveal: 0
    property real pageProgress: 1
    property real radius: Theme.radiusFor(section) * (centeredMotion ? 1.5 : 1.4)
    readonly property bool entering: timeline.entering
    property string islandId: section
    readonly property bool island: !!output && Theme.islandFor(islandId)
    readonly property var barItem: island ? Islands.barFor(output) : null
    property string sourceModule: ""
    readonly property string zone: !barItem || Theme.centerOnly || Theme.layout.islandPlacement === 1 || !sourceModule
        ? "center" : Theme.barModules.find(m => m.enabled && m.id === sourceModule)?.zone ?? "center"
    readonly property var group: barItem?.groupFor(zone) ?? null
    readonly property bool attached: keepBar && !!barItem
    readonly property alias islandSurface: surface
    readonly property bool replacesPill: !keepBar && !toastStack && !!barItem && width <= barItem.spaceFor(zone)
    readonly property real originX: !barItem ? (parent?.width ?? width) / 2
        : zone === "center" ? barItem.pillX : barItem.x + group.x + group.width / 2
    readonly property real originWidth: attached && barItem?.joined ? barItem.stripWidth : Math.max(52, group?.width ?? 0)
    readonly property real insetFromEdge: attached ? Theme.barHeight : replacesPill ? 1 : Theme.barHeight + 4
    readonly property real islandX: zone === "left" ? barItem.x
        : zone === "right" ? barItem.x + barItem.width - width
        : Math.round(Math.max(6, Math.min(parent.width - width - 6, originX - width / 2)))
    readonly property real islandY: Theme.bottomBar ? parent.height - height - insetFromEdge : insetFromEdge
    readonly property bool presenting: island && reveal > 0

    function registerPanel(active: bool): void {
        const key = toastStack ? "toasts" : "panels";
        Islands[key] = active ? Islands[key].concat([panel]) : Islands[key].filter(item => item !== panel);
    }
    onPresentingChanged: registerPanel(presenting)
    Component.onDestruction: if (presenting) registerPanel(false)

    opacity: attached ? 1 : island ? Math.min(1, reveal * 6) : reveal
    scale: island ? 1 : 1 - (compactMotion ? 0.015 : 0.035) * (1 - reveal)
    transformOrigin: centeredMotion ? Item.Center : Theme.bottomBar ? Item.Bottom : Item.Top
    transform: Translate {
        y: panel.island || panel.centeredMotion ? 0 : (panel.reveal - 1) * (Theme.bottomBar ? -6 : 6)
    }
    signal exitFinished()
    function snap(open: bool): void { timeline.run(open, true); }
    function enter(): void { timeline.run(true); }
    function leave(): void { timeline.run(false); }
    PanelMotion {
        id: timeline
        panel: panel
        onFinishedClosing: panel.exitFinished()
    }

    // Attached panels keep their controls and input here. BarCluster paints
    // the entire background so the compositor applies blur only once.
    Item {
        x: panel.attached ? -panel.x : 0
        width: panel.attached ? (panel.parent?.width ?? panel.width) : panel.width
        height: panel.height
        clip: panel.attached

        Rectangle {
            id: surface
            readonly property real t: panel.island ? panel.reveal : 1
            readonly property real across: 1 - (1 - t) * (1 - t)
            readonly property real down: t * (0.65 + 0.35 * t)
            readonly property real barSlice: panel.attached ? Theme.barHeight - 1 : 0
            readonly property real targetWidth: panel.attached ? Math.max(panel.width, panel.originWidth) : panel.width
            readonly property real targetLeft: !panel.attached ? 0
                : panel.zone === "right" ? panel.x + panel.width - targetWidth
                : panel.zone === "left" ? panel.x : panel.x + (panel.width - targetWidth) / 2
            width: !panel.island ? panel.width : targetWidth + (panel.originWidth - targetWidth) * (1 - across)
            height: (Theme.barHeight - 2) * (1 - down) + (panel.height + barSlice) * down
            x: !panel.island ? 0 : targetLeft * across
                + (panel.originX - (panel.attached ? 0 : panel.x) - panel.originWidth / 2) * (1 - across)
            y: panel.attached ? (Theme.bottomBar ? panel.height + barSlice - height : -barSlice)
                : (Theme.bottomBar ? panel.height - height : 0)
                    + (Theme.bottomBar ? 1 : -1) * (panel.insetFromEdge - 1) * (1 - down)
            radius: panel.radius + (Math.min(Theme.barHeight / 2, Theme.radiusFor("bar") * 1.3) - panel.radius) * (1 - t)
            readonly property real backdrop: panel.toastStack && !panel.attached ? 1 - body.opacity : 1
            color: background(Theme.surface)
            border.color: background(Theme.outlineVariant)
            function background(base: color): color {
                if (panel.attached) return "transparent";
                const c = Theme.backgroundFor(panel.section, base);
                return panel.toastStack ? Qt.rgba(c.r, c.g, c.b, c.a * backdrop) : c;
            }
            clip: true
            Item {
                width: parent.width
                height: Math.max(0, parent.height - surface.barSlice)
                y: Theme.bottomBar ? 0 : surface.barSlice
                clip: panel.attached
                Item {
                    id: body
                    width: panel.width
                    height: panel.height
                    x: panel.attached ? panel.x - surface.x : (parent.width - width) / 2
                    y: (Theme.bottomBar ? parent.height - height : 0)
                        + (Theme.bottomBar ? 14 : -14) * (1 - surface.t) + 6 * (1 - panel.pageProgress)
                    opacity: Math.max(0, Math.min(1, (surface.t - 0.38) / 0.62)) * panel.pageProgress
                }
            }
        }
    }
}
