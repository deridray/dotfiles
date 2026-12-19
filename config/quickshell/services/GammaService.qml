pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property string status: ""
    property bool restartPending: false

    function setValue(key: string, value: real): void {
        const ranges = {
            gammaMaster: [0.5, 2.5],
            gammaRed: [0.5, 1.5],
            gammaGreen: [0.5, 1.5],
            gammaBlue: [0.5, 1.5],
            gammaBrightness: [0.5, 1.0]
        };
        if (!ranges[key] || !Number.isFinite(value)) return;
        Theme[key] = Math.max(ranges[key][0], Math.min(ranges[key][1], value));
        Theme.gammaEnabled = true;
        Theme.saveAppearance();
    }

    function setEnabled(enabled: bool): void {
        Theme.gammaEnabled = enabled;
        Theme.saveAppearance();
    }

    function reset(): void {
        Theme.gammaEnabled = false;
        Theme.gammaMaster = 1;
        Theme.gammaRed = 1;
        Theme.gammaGreen = 1;
        Theme.gammaBlue = 1;
        Theme.gammaBrightness = 1;
        Theme.saveAppearance();
    }

    function schedule(): void {
        if (!applyTimer.running) applyTimer.start();
    }

    function apply(): void {
        if (restartPending) return;
        if (gammaProcess.running) {
            restartPending = true;
            gammaProcess.running = false;
        } else launch();
    }

    function launch(): void {
        if (!Theme.gammaEnabled) {
            status = "";
            return;
        }
        const master = Theme.gammaMaster;
        const levels = [Theme.gammaRed, Theme.gammaGreen, Theme.gammaBlue]
            .map(channel => (master * channel).toFixed(3)).join(":");
        const brightness = Theme.gammaBrightness.toFixed(3);
        gammaProcess.command = ["gammastep", "-m", "wayland", "-l", "0:0",
            "-t", "6500:6500", "-r", "-P", "-g", levels,
            "-b", brightness + ":" + brightness];
        gammaProcess.running = true;
    }

    Component.onCompleted: schedule()

    Connections {
        target: Theme
        function onGammaEnabledChanged() { root.schedule(); }
        function onGammaMasterChanged() { root.schedule(); }
        function onGammaRedChanged() { root.schedule(); }
        function onGammaGreenChanged() { root.schedule(); }
        function onGammaBlueChanged() { root.schedule(); }
        function onGammaBrightnessChanged() { root.schedule(); }
    }

    Timer {
        id: applyTimer
        interval: 85
        onTriggered: root.apply()
    }

    Process {
        id: gammaProcess
        stderr: StdioCollector {
            onStreamFinished: {
                if (text.includes("Zero outputs") || text.includes("failed to connect"))
                    root.status = "gamma control unavailable on this display";
            }
        }
        onStarted: root.status = ""
        onExited: (code, exitStatus) => {
            if (root.restartPending) {
                root.restartPending = false;
                root.launch();
            } else if (Theme.gammaEnabled && code !== 0 && !root.status) {
                root.status = "Gammastep cannot control this display";
            }
        }
    }
}
