import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import "../services"

Item {
    id: root
    readonly property bool icons: Theme.iconsFor("volume")
    readonly property int displayMode: Theme.overrideFor("volume").displayMode ?? 0

    property bool controlOpen: false
    signal openAudioControl()

    readonly property PwNode sink: Indicators.sink
    readonly property bool audioReady: Indicators.audioReady
    readonly property bool muted: Indicators.muted
    readonly property int volumePercent: Indicators.volumePercent
    readonly property string volumeIcon: Indicators.volumeIcon

    property bool pulseActive: false
    onVolumePercentChanged: pulse()
    onMutedChanged: pulse()

    function pulse(): void {
        pulseActive = true;
        pulseTimer.restart();
    }

    Timer {
        id: pulseTimer
        interval: 380
        repeat: false
        onTriggered: root.pulseActive = false
    }

    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    implicitWidth: row.implicitWidth + Theme.paddingFor("volume") * 2
    implicitHeight: Theme.barHeight - 8

    ModuleLine {
        hovered: root.parent?.lineHovered ?? false
        active: root.pulseActive
        color: root.muted ? Theme.error : Theme.accentFor("volume")
    }

    Row {
        id: row
        layoutDirection: root.displayMode === 1 ? Qt.RightToLeft : Qt.LeftToRight
        anchors.centerIn: parent
        spacing: Theme.spacingFor("volume")
        scale: mouseArea.pressed ? 0.93 : 1.0

        Behavior on scale {
            NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
        }

        Text {
            visible: root.icons && !Theme.formatHasIcon("volume")
            anchors.verticalCenter: parent.verticalCenter
            text: root.volumeIcon
            font.family: Theme.barIconFamily
            width: Math.ceil(font.pixelSize * 1.25)
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: Theme.px("volume", Theme.iconSizeFor("volume"))
            color: root.controlOpen
                ? Theme.accentFor("volume")
                : (root.muted ? Theme.error : Theme.accentFor("volume"))

            Behavior on color {
                ColorAnimation { duration: 140 }
            }
        }

        Text {
            visible: Theme.hasFormat("volume") || !root.icons || root.displayMode !== 2
            anchors.verticalCenter: parent.verticalCenter
            text: Theme.formatText("volume", {
                value: root.muted ? "muted" : root.volumePercent,
                percent: root.volumePercent,
                state: root.muted ? "muted" : "active",
                icon: root.volumeIcon
            }, root.muted ? "muted" : (root.volumePercent + "%"))
            width: Math.min(implicitWidth, Theme.maxWidthFor("volume", 220))
            elide: Text.ElideRight
            font.family: Theme.formatHasIcon("volume") ? Theme.monoFamily : Theme.fontFor("volume")
            font.pixelSize: Theme.px("volume", Theme.fontSize - 1)
            font.weight: Theme.fontWeightFor("volume")
            color: root.controlOpen
                ? Theme.accentFor("volume")
                : (root.muted ? Theme.textOnSurfaceVariant : Theme.textOnSurface)

            Behavior on color {
                ColorAnimation { duration: 140 }
            }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor

        onPressed: root.parent.clearHighlight()
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                if (root.audioReady) {
                    root.sink.audio.muted = !root.sink.audio.muted;
                }
            } else {
                root.openAudioControl();
            }
        }

        onWheel: wheel => {
            if (!root.audioReady) return;
            const step = Number(Theme.overrideFor("volume").wheelStep ?? 2) / 100;
            const delta = wheel.angleDelta.y > 0 ? step : (wheel.angleDelta.y < 0 ? -step : 0);
            if (delta !== 0) {
                root.sink.audio.volume = Math.max(0.0, Math.min(1.5, root.sink.audio.volume + delta));
            }
        }
    }
}
