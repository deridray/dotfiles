import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: flyout
    readonly property int placement: Theme.layout.flyoutY ?? 0
    readonly property int motion: Theme.layout.flyoutMotion ?? 0
    readonly property color accent: Theme.accentFor("flyout")

    // A shallow, click-through layer gives the island room to expand horizontally.
    readonly property bool docked: Theme.islandFor("flyout")
    anchors {
        top: docked ? !Theme.bottomBar : flyout.placement === 2
        bottom: docked ? Theme.bottomBar : flyout.placement === 0
        left: docked || Theme.layout.flyoutX === 1
        right: docked || Theme.layout.flyoutX === 2
    }
    margins {
        left: docked ? 0 : 32
        right: docked ? 0 : 32
        top: !docked && flyout.placement === 2 ? Theme.launcherInset(false) : 0
        bottom: !docked && flyout.placement === 0 ? Theme.launcherInset(true) : 0
    }
    implicitWidth: 288
    implicitHeight: card.height + (docked ? card.insetFromEdge : 14)
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell-flyout"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    color: "transparent"
    mask: Region {}
    visible: hold.running || card.opacity > 0

    // Keep the outgoing labels independent of the newly reported state.
    property var current: null
    property var previous: null
    property real progress: 1
    function present(kind: string): void {
        const volume = kind === "volume";
        const language = kind === "language";
        const meter = volume || kind === "brightness";
        const percent = volume ? Indicators.volumePercent : Indicators.brightnessPercent;
        const next = {
            kind: kind,
            icon: volume ? (Indicators.muted ? "" : Indicators.volumeIcon)
                : kind === "brightness" ? "" : language ? "" : kind === "num" ? "" : "",
            label: meter ? "" : language ? Indicators.layoutName : kind + " lock",
            value: meter ? percent + "%" : language ? Indicators.code
                : Indicators[kind] === 1 ? "on" : "off",
            muted: volume && Indicators.muted,
            percent: meter ? percent : 0,
            meter: meter
        };
        const change = hold.running && motion !== 2 && current
            && (current.kind !== kind || current.muted !== next.muted || (!meter && current.value !== next.value)
                || (language && current.label !== next.label));
        if (change) previous = current;
        current = next;
        if (change) swap.restart();
        if (!hold.running) {
            if (motion === 2) card.snap(true);
            else card.enter();
        }
        hold.restart();
    }
    Connections {
        target: Indicators
        function onShow(kind) { flyout.present(kind); }
    }
    Timer {
        id: hold
        interval: 1450
        onTriggered: {
            if (flyout.motion === 2) card.snap(false);
            else card.leave();
        }
    }
    NumberAnimation {
        id: swap
        target: flyout
        property: "progress"
        from: 0
        to: 1
        duration: Theme.animationMs(155, "flyout")
        easing.type: Easing.OutCubic
        onFinished: flyout.previous = null
    }

    PanelCard {
        id: card
        section: "flyout"
        output: flyout.screen
        centeredMotion: true
        scale: 1
        radius: Theme.radiusFor("flyout")
        width: 288
        height: Math.max(56, Theme.fontSizeFor("flyout") + 38)
        x: island ? islandX : 0
        readonly property int restingY: flyout.placement === 2 ? 0 : flyout.placement === 0 ? 14 : 7
        y: island ? islandY : restingY + (flyout.motion === 0 ? (flyout.placement === 0 ? -7 : 7) * (1 - opacity) : 0)
        Repeater {
            model: 2
            delegate: RowLayout {
                id: row
                required property int index
                readonly property bool incoming: index === 1
                readonly property var info: incoming ? flyout.current : flyout.previous
                readonly property bool meter: !!info?.meter
                visible: !!info && opacity > 0
                opacity: incoming ? flyout.progress : 1 - flyout.progress
                x: 16
                y: 16 + (flyout.motion === 0 ? 14 * (incoming ? 1 - flyout.progress : -flyout.progress) : 0)
                width: card.width - 32
                height: card.height - 32
                spacing: 14
                Text {
                    Layout.preferredWidth: 24
                    horizontalAlignment: Text.AlignHCenter
                    font.family: Theme.barIconFamily
                    font.pixelSize: Theme.px("flyout", 17)
                    color: flyout.accent
                    text: row.info?.icon ?? ""
                }
                Rectangle {
                    visible: row.meter
                    Layout.fillWidth: true
                    implicitHeight: 6
                    radius: 3
                    color: Theme.surfaceContainerHighest
                    Rectangle {
                        height: parent.height
                        width: parent.width * Math.min(1, Math.max(0, (row.info?.percent ?? 0) / 100))
                        radius: 3
                        color: row.info?.muted ? Theme.outline : flyout.accent
                        Behavior on width {
                            enabled: row.incoming && hold.running && row.meter && flyout.motion !== 2
                            NumberAnimation { duration: Theme.animationMs(75, "flyout"); easing.type: Easing.OutCubic }
                        }
                    }
                }
                DashMono {
                    visible: !row.meter
                    section: "flyout"
                    Layout.fillWidth: true
                    text: row.info?.label ?? ""
                }
                DashMono {
                    section: "flyout"
                    color: flyout.accent
                    horizontalAlignment: Text.AlignRight
                    Layout.minimumWidth: 42
                    text: row.info?.value ?? ""
                }
            }
        }
    }
}
