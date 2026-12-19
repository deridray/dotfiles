pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.UPower

Singleton {
    id: root
    property bool caffeine: false
    readonly property string source: UPower.onBattery ? "battery" : "charging"
    readonly property var profile: Theme.overrideFor("powerManagement")[source] ?? ({})
    readonly property var lidActions: ["system", "ignore", "lock", "screen off", "suspend", "power off"]
    readonly property string lidAction: lidActions.includes(profile.lid) ? profile.lid : "system"

    function configure(sourceName: string, key: string, value): void {
        const next = Object.assign({}, Theme.overrideFor("powerManagement")[sourceName]);
        next[key] = value;
        Theme.setOverride("powerManagement", sourceName, next);
    }

    function seconds(key: string): int {
        const minutes = profile[key];
        return Number.isInteger(minutes) && minutes > 0 && minutes <= 1440 ? minutes * 60 : 0;
    }

    function action(name: string): void {
        Quickshell.execDetached(["bash", Quickshell.shellPath("session-action.sh"), name]);
    }

    IdleMonitor {
        id: lockIdle
        timeout: root.seconds("lock")
        enabled: !root.caffeine && timeout > 0
        onIsIdleChanged: if (enabled && isIdle) root.action("lock")
    }
    IdleMonitor {
        id: displayIdle
        timeout: root.seconds("screen")
        enabled: !root.caffeine && timeout > 0
    }
    IdleMonitor {
        id: sleepIdle
        timeout: root.seconds("suspend")
        enabled: !root.caffeine && timeout > 0
        onIsIdleChanged: if (enabled && isIdle) root.action("suspend")
    }
    IdleMonitor {
        id: shutdownIdle
        timeout: root.seconds("shutdown")
        enabled: !root.caffeine && timeout > 0
        onIsIdleChanged: {
            if (!enabled || !isIdle) return;
            Quickshell.execDetached(["notify-send", "-u", "critical", "-t", "30000",
                "Power off in 30 seconds", "Move the pointer or press a key to cancel."]);
            countdown.restart();
        }
    }
    Timer {
        id: countdown
        interval: 30000
        onTriggered: if (shutdownIdle.enabled && shutdownIdle.isIdle) root.action("poweroff")
    }
    Connections {
        target: shutdownIdle
        function onIsIdleChanged() { if (!shutdownIdle.isIdle) countdown.stop(); }
        function onEnabledChanged() { if (!shutdownIdle.enabled) countdown.stop(); }
    }
    onSourceChanged: countdown.stop()
    onCaffeineChanged: if (caffeine) countdown.stop()

    readonly property bool blank: (displayIdle.enabled && displayIdle.isIdle) || lidBlank
    LazyLoader {
        active: root.blank
        Process {
            command: ["sh", Quickshell.shellPath("power/display.sh"), "--sleep"]
            stdinEnabled: true
            running: true
            onExited: code => {
                if (code && root.blank) console.warn("Display power control unavailable", code);
            }
        }
    }

    // Take over the lid switch only for a custom action, after logind grants it.
    property bool lidBlank: false
    property bool lidReady: false
    property bool lidFailed: false
    property string lastLid: ""
    readonly property bool customLid: lidAction !== "system"
    onLidActionChanged: {
        if (!customLid) lidReady = false;
        lidFailed = false;
        lastLid = "";
        lidBlank = false;
    }
    LazyLoader {
        active: root.customLid && !root.lidFailed
        Process {
            command: ["systemd-inhibit", "--what=handle-lid-switch", "--mode=block",
                "--who=Quickshell", "--why=Custom laptop lid action", "--no-ask-password",
                "sh", "-c", "echo ready; exec cat"]
            running: true
            stdinEnabled: true
            stdout: SplitParser {
                onRead: line => {
                    if (line.trim() === "ready") root.lidReady = true;
                }
            }
            onExited: {
                root.lidReady = false;
                root.lidFailed = root.customLid;
                root.lidBlank = false;
            }
        }
    }
    FileView {
        id: lid
        path: root.lidReady ? "/proc/acpi/button/lid/LID/state" : ""
        onLoaded: {
            if (!root.lidReady) return;
            const state = text().trim().split(/\s+/).pop();
            if (state !== "open" && state !== "closed") return;
            const previous = root.lastLid;
            root.lastLid = state;
            if (state === "open") root.lidBlank = false;
            if (previous !== "open" || state !== "closed") return;
            switch (root.lidAction) {
            case "lock": root.action("lock"); break;
            case "screen off": root.lidBlank = true; break;
            case "suspend": root.action("suspend"); break;
            case "power off": root.action("poweroff"); break;
            }
        }
        onLoadFailed: {
            if (!root.lidReady) return;
            root.lidReady = false;
            root.lidFailed = true;
            root.lidBlank = false;
        }
    }
    Timer {
        interval: 300
        running: root.lidReady && !root.lidFailed
        repeat: true
        onTriggered: lid.reload()
    }
}
