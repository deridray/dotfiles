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

    readonly property PwNode sink: Pipewire.defaultAudioSink

    PwObjectTracker {
        objects: root.sink ? [root.sink] : []
    }

    readonly property bool audioReady: sink !== null && sink.ready && sink.audio !== null && !isNaN(sink.audio.volume)
    readonly property bool muted: audioReady ? sink.audio.muted : false
    readonly property int volumePercent: audioReady ? Math.round(sink.audio.volume * 100) : 0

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

    readonly property string volumeIcon: {
        if (muted || volumePercent === 0) return "󰝟";
        if (volumePercent < 35) return "󰕿";
        if (volumePercent < 70) return "󰖀";
        return "󰕾";
    }

    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    implicitWidth: row.implicitWidth + Theme.paddingFor("volume") * 2
    implicitHeight: Theme.barHeight - 8

    ModuleLine {
        hovered: mouseArea.containsMouse
        active: root.pulseActive
        color: root.muted ? Theme.error : Theme.primary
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
            visible: root.icons
            anchors.verticalCenter: parent.verticalCenter
            text: root.volumeIcon
            font.family: Theme.monoFamily
            font.pixelSize: Theme.px("volume", Theme.iconSize)
            color: root.controlOpen
                ? Theme.primary
                : (root.muted ? Theme.error : Theme.primary)

            Behavior on color {
                ColorAnimation { duration: 140 }
            }
        }

        Text {
            visible: !root.icons || root.displayMode !== 2
            anchors.verticalCenter: parent.verticalCenter
            text: root.muted ? "muted" : (root.volumePercent + "%")
            font.family: Theme.fontFor("volume")
            font.pixelSize: Theme.px("volume", Theme.fontSize - 1)
            font.weight: Font.Medium
            color: root.controlOpen
                ? Theme.primary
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
            const step = 0.02;
            const delta = wheel.angleDelta.y > 0 ? step : (wheel.angleDelta.y < 0 ? -step : 0);
            if (delta !== 0) {
                root.sink.audio.volume = Math.max(0.0, Math.min(1.5, root.sink.audio.volume + delta));
            }
        }
    }
}
