pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: config
    readonly property string directory: Quickshell.env("HOME") + "/.config/mango/conf.d/"
    property var values: ({})
    property var pending: ({})
    property string error: ""
    readonly property bool ready: appearance.loaded

    function setValue(key: string, value: real): void {
        if (!ready || !Number.isFinite(value) || values[key] === value) return;
        error = "";
        const change = {};
        change[key] = value;
        values = Object.assign({}, values, change);
        pending = Object.assign({}, pending, change);
        flush.restart();
    }

    // Coalesce slider events. Replace only the last active definition, retaining
    // indentation, separators, comments and the original line endings.
    Timer {
        id: flush
        interval: 100
        onTriggered: {
            if (!appearance.loaded) return;
            const lines = appearance.text().split("\n");
            for (const key of Object.keys(config.pending)) {
                const pattern = new RegExp("^\\s*" + key + "\\s*=");
                let index = lines.length - 1;
                while (index >= 0 && !pattern.test(lines[index])) --index;
                if (index < 0) {
                    config.error = "Missing setting · " + key;
                    continue;
                }
                lines[index] = lines[index].replace(/^(\s*\w+\s*=\s*)[^#\s]+/, (_, prefix) => prefix + config.pending[key]);
            }
            config.pending = {};
            appearance.setText(lines.join("\n"));
        }
    }

    FileView {
        id: appearance
        path: config.directory + "appearance.toml"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const parsed = {};
            for (const line of text().split("\n")) {
                const pair = /^\s*(\w+)\s*=\s*([-+.0-9]+)\s*(?:#.*)?$/.exec(line);
                if (pair) parsed[pair[1]] = Number(pair[2]);
            }
            config.values = Object.assign(parsed, config.pending);
            if (Object.keys(config.pending).length) flush.restart();
        }
        onSaveFailed: { config.error = "Could not save appearance"; reload() }
        onLoadFailed: config.error = "Could not read Mango appearance"
    }
}
