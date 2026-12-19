pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

Singleton {
    id: root
    signal show(string kind)

    readonly property PwNode sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: root.sink ? [root.sink] : [] }
    readonly property bool audioReady: !!sink?.ready && !!sink.audio && isFinite(sink.audio.volume)
    readonly property bool muted: audioReady && sink.audio.muted
    readonly property int volumePercent: audioReady ? Math.round(sink.audio.volume * 100) : 0
    readonly property string volumeIcon: muted || !volumePercent ? "" : volumePercent < 35 ? "" : volumePercent < 70 ? "" : ""

    // Ignore the initial PipeWire snapshot when the output connects.
    property bool tracking: false
    onSinkChanged: armAudio.restart()
    onAudioReadyChanged: armAudio.restart()
    Timer {
        id: armAudio
        interval: 250
        running: true
        onRunningChanged: if (running) root.tracking = false
        onTriggered: root.tracking = root.audioReady
    }
    onMutedChanged: if (tracking && audioReady) show("volume")
    onVolumePercentChanged: if (tracking && audioReady) show("volume")

    // Resolve the same display backlight as the Mango brightness keys once.
    property int brightnessPercent: -1
    property int brightnessMax: 0
    Process {
        running: true
        command: ["brightnessctl", "-m", "info"]
        stdout: SplitParser {
            onRead: line => {
                const fields = line.trim().split(",");
                if (fields[1] !== "backlight" || !(Number(fields[4]) > 0)) return;
                root.brightnessMax = Number(fields[4]);
                backlight.path = "/sys/class/backlight/" + fields[0] + "/brightness";
            }
        }
    }
    FileView {
        id: backlight
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            if (brightnessTimer.running || writeBrightness.running) return;
            const raw = text().trim();
            if (!raw || !isFinite(Number(raw))) return;
            const pct = Math.round(Number(raw) * 100 / root.brightnessMax);
            const previous = root.brightnessPercent;
            root.brightnessPercent = pct;
            if (previous >= 0 && previous !== pct) root.show("brightness");
        }
    }
    function setBrightness(value: real): void {
        const pct = Math.max(5, Math.min(100, Math.round(value)));
        if (pct === brightnessPercent || !backlight.path) return;
        brightnessPercent = pct;
        show("brightness");
        if (!brightnessTimer.running) brightnessTimer.start();
    }
    Timer {
        id: brightnessTimer
        interval: 60
        onTriggered: {
            if (writeBrightness.running) restart();
            else writeBrightness.running = true;
        }
    }
    Process {
        id: writeBrightness
        command: ["brightnessctl", "set", root.brightnessPercent + "%"]
        onExited: backlight.reload()
    }

    // Some drivers change brightness without emitting a file event.
    Timer {
        running: !!backlight.path
        interval: 120
        repeat: true
        onTriggered: if (!brightnessTimer.running && !writeBrightness.running) backlight.reload()
    }

    readonly property string layoutName: KeyboardState.layoutName
    readonly property string code: KeyboardState.code
    readonly property int caps: KeyboardState.caps
    readonly property int num: KeyboardState.num
    function nextLayout(): void { KeyboardState.nextLayout(); }
    Connections {
        target: KeyboardState
        function onShow(kind) { root.show(kind); }
    }
}
