pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // Map of monitor name -> array of tag objects:
    // [{ index, is_active, is_urgent, layout, client_count }, ...]
    property var monitorsTags: ({})
    property string defaultMonitor: ""

    function tagsForScreen(screenName: string): var {
        if (screenName && monitorsTags[screenName])
            return monitorsTags[screenName];
        if (defaultMonitor && monitorsTags[defaultMonitor])
            return monitorsTags[defaultMonitor];
        return [];
    }

    property string lastSnapshot: ""
    function handleLine(line: string): void {
        const trimmed = line.trim();
        if (!trimmed.startsWith("{") || trimmed === lastSnapshot) return;
        try {
            const data = JSON.parse(trimmed);
            if (!data.all_tags || !Array.isArray(data.all_tags)) return;
            const next = {};
            let firstMon = "";
            for (let i = 0; i < data.all_tags.length; i++) {
                const entry = data.all_tags[i];
                if (entry && entry.monitor && Array.isArray(entry.tags)) {
                    next[entry.monitor] = entry.tags;
                    if (!firstMon) firstMon = entry.monitor;
                }
            }
            lastSnapshot = trimmed;
            restartTimer.interval = 1000;
            monitorsTags = next;
            if (firstMon) defaultMonitor = firstMon;
        } catch (e) {
            // Ignore partial/malformed lines
        }
    }

    function activateTag(index: int): void {
        Quickshell.execDetached(["mmsg", "dispatch", "view," + index]);
    }

    function toggleTag(index: int): void {
        Quickshell.execDetached(["mmsg", "dispatch", "toggleview," + index]);
    }

    function viewPrev(): void {
        Quickshell.execDetached(["mmsg", "dispatch", "viewtoleft_have_client"]);
    }

    function viewNext(): void {
        Quickshell.execDetached(["mmsg", "dispatch", "viewtoright_have_client"]);
    }

    function switchLayout(): void {
        Quickshell.execDetached(["mmsg", "dispatch", "switch_layout"]);
    }

    Process {
        id: watchProc
        running: true
        command: ["mmsg", "watch", "all-tags"]
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: line => root.handleLine(line)
        }
        onExited: restartTimer.restart()
    }

    Timer {
        id: restartTimer
        interval: 1000
        repeat: false
        onTriggered: {
            interval = Math.min(30000, interval * 2);
            watchProc.running = true;
        }
    }
}
