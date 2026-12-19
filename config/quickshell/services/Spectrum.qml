pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: spectrum
    property int listeners: 0
    property var levels: []
    readonly property int bands: 36

    readonly property var options: Theme.overrideFor("visualizer")
    readonly property bool desktop: options.desktopAudio === true
    // Older configurations used a single preference for both sources.
    readonly property bool hideMediaIdle: (options.hideMediaIdle ?? options.hideIdle) === true
    readonly property bool hideDesktopIdle: (options.hideDesktopIdle ?? options.hideIdle) === true
    readonly property bool hideIdle: desktop ? hideDesktopIdle : hideMediaIdle
    readonly property bool monitoring: listeners > 0 && (desktop || MediaService.isPlaying)
    property bool audible: false
    readonly property bool shown: hideIdle ? monitoring && audible : desktop || !!MediaService.player

    // Keep listening while hidden so desktop audio can wake the display.
    Timer {
        id: silence
        interval: 650
        onTriggered: spectrum.reset()
    }

    function reset() {
        silence.stop();
        audible = false;
        levels = [];
    }

    // One output monitor shared by every screen and the dashboard.
    LazyLoader {
        active: spectrum.monitoring
        onActiveChanged: if (!active) spectrum.reset()
        Process {
            command: ["cava", "-p", Quickshell.shellPath("services/visualizer.conf")]
            running: true
            stdout: SplitParser {
                splitMarker: "\n"
                onRead: line => {
                    const values = line.split(";");
                    if (values.length < spectrum.bands) return;
                    const frame = [];
                    for (let i = 0; i < spectrum.bands; ++i)
                        frame.push(Math.min(1, Math.max(0, Number(values[i]) / 100 || 0)));
                    if (frame.some(value => value > 0)) {
                        silence.restart();
                        spectrum.audible = true;
                        spectrum.levels = frame;
                    } else if (spectrum.levels.length) {
                        spectrum.levels = [];
                    }
                }
            }
            onExited: spectrum.reset()
        }
    }
}
