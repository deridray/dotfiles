pragma Singleton

import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    signal show(string kind)

    property string layoutName: ""
    readonly property string code: {
        const name = layoutName.split(" (")[0];
        return ({english: "en", ukrainian: "ua", russian: "ru"})[name] || name.slice(0, 2);
    }
    function setLayout(name: string): void {
        name = name.trim().toLowerCase();
        if (!name || name === layoutName) return;
        const initial = !layoutName;
        layoutName = name;
        if (!initial) show("language");
    }
    function nextLayout(): void {
        Quickshell.execDetached(["mmsg", "dispatch", "switch_keyboard_layout,0"]);
    }
    Process {
        id: layouts
        running: true
        command: ["mmsg", "watch", "keyboardlayout"]
        stdout: SplitParser {
            onRead: line => {
                if (!line.startsWith("{")) return;
                try {
                    const name = JSON.parse(line).layout;
                    if (name) root.setLayout(name);
                } catch (e) { return; }
            }
        }
        onExited: reconnect.restart()
    }
    Timer { id: reconnect; interval: 2000; onTriggered: layouts.running = true }

    // Mango has no lock-state IPC. Prefer the lowest input number for each LED.
    property int caps: -1
    property int num: -1
    FolderListModel {
        folder: "file:///sys/class/leds"
        showFiles: false
        onStatusChanged: if (status === FolderListModel.Ready) {
            const first = {caps: Infinity, num: Infinity};
            for (let i = 0; i < count; ++i) {
                const match = /^input([0-9]+)::(caps|num)lock$/.exec(get(i, "fileName"));
                if (match) first[match[2]] = Math.min(first[match[2]], Number(match[1]));
            }
            for (const key of ["caps", "num"]) {
                const led = key === "caps" ? capsLed : numLed;
                led.path = isFinite(first[key]) ? "/sys/class/leds/input" + first[key] + "::" + key + "lock/brightness" : "";
            }
        }
    }
    function updateLock(key: string, state: string): void {
        const value = state.trim();
        if (value !== "1" && value !== "0") return;
        const previous = root[key];
        root[key] = Number(value);
        if (previous !== -1 && previous !== root[key]) show(key);
    }
    FileView {
        id: capsLed
        onPathChanged: root.caps = -1
        onLoaded: root.updateLock("caps", text())
    }
    FileView {
        id: numLed
        onPathChanged: root.num = -1
        onLoaded: root.updateLock("num", text())
    }
    Timer {
        running: !!capsLed.path || !!numLed.path
        interval: 120
        repeat: true
        onTriggered: {
            if (capsLed.path) capsLed.reload();
            if (numLed.path) numLed.reload();
        }
    }
}
