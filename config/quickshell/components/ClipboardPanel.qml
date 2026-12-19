import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../services"

FocusScope {
    id: root
    required property real availableHeight
    required property int inset
    required property bool entering
    signal close()
    implicitHeight: content.implicitHeight + 2 * inset
    function focusSearch() { search.forceActiveFocus(); }

    readonly property string pinDb: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state")
        + "/quickshell-clipboard/pins.db"
    readonly property string thumbnailDir: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache")
        + "/quickshell/clipboard-thumbnails"
    property var pins: []
    property var historyRows: []
    readonly property var entries: {
        if (!pins.length) return historyRows;
        const labels = new Set(pins.map(row => row.label));
        return pins.concat(historyRows.filter(row => !row.pinnable || !labels.has(row.label)));
    }
    readonly property bool busy: wipe.running || pinEdit.running || pinList.running
    readonly property int sizing: Theme.launcherOptions.clipboardSizing ?? 0
    readonly property bool expanded: sizing === 1 || (sizing === 0 && !!selected?.format)
    readonly property real overhead: 2 * root.inset + 4 * content.spacing + searchRow.implicitHeight
        + (header.visible ? header.implicitHeight + content.spacing : 0)
        + footer.implicitHeight + 18
    readonly property real listSpace: availableHeight - Theme.barHeight - 2 * Theme.marginFor("launcher") - overhead
    readonly property int maxRows: Math.max(1, Math.min(Theme.launcherRowCount,
        Math.floor((listSpace + Theme.launcherRowGap) / (Theme.launcherRowHeight + Theme.launcherRowGap))))
    readonly property int rowCount: Math.max(1, Math.min(list.count, maxRows))
    readonly property real rowsHeight: rowCount * Theme.launcherRowHeight + (rowCount - 1) * Theme.launcherRowGap
    readonly property real previewHeight: Math.max(Theme.launcherRowHeight, Math.min(listSpace, 480 - overhead))

    property string pinError: ""
    property string status: "loading…"
    readonly property var selected: list.model[list.currentIndex] ?? null
    property string preview: ""
    property var thumbnailReady: ({})
    property string pendingThumbKey: ""
    property string pendingThumbPath: ""

    function parse(data, pinned) {
        const rows = [];
        for (const line of data.split("\n")) {
            const match = /^(\d+)\t(.*)$/.exec(line);
            if (!match) continue;
            const image = /^\[\[ binary data .* (png|jpg|jpeg|webp|gif|bmp) (\d+x\d+) \]\]$/i.exec(match[2]);
            rows.push({ key: match[1], pinned: pinned, pinnable: !match[2].startsWith("[[ binary data "),
                        format: image ? image[1].toLowerCase() : "",
                        label: image ? image[1].toUpperCase() + "  " + image[2] : match[2] });
        }
        return rows;
    }

    function copy(entry) {
        if (!entry || wipe.running) return;
        if (entry.format) warmThumbnail(entry);
        const db = entry.pinned ? pinDb : "";
        Quickshell.execDetached(["sh", "-c",
            'if [ -n "$1" ]; then cliphist -db-path "$1" decode "$2"; else cliphist decode "$2"; fi | wl-copy',
            "copy", db, entry.key]);
        close();
    }

    function warmThumbnail(entry): void {
        if (!entry?.format || entry.pinned || thumbnailJobs.running || thumbnailReady[entry.key]) return;
        thumbnailJobs.key = entry.key;
        thumbnailJobs.path = thumbnailDir + "/" + Qt.md5(entry.key) + ".png";
        thumbnailJobs.command = ["sh", "-c",
            'mkdir -p -- "$1" && cliphist decode "$2" | magick -limit thread 2 - "${3}:-[0]" -thumbnail "640x400>" -strip "png:$4"',
            "thumbnail", root.thumbnailDir, entry.key, entry.format, thumbnailJobs.path];
        thumbnailJobs.running = true;
    }

    function togglePin(entry): void {
        if (!entry?.pinnable || busy) return;
        confirm.stop();
        pinError = "";
        pinEdit.exec(["bash", "-o", "pipefail", "-c", entry.pinned
            ? 'printf "%s\\t\\n" "$2" | cliphist -db-path "$1" delete'
            : 'umask 077; mkdir -p -- "$(dirname "$1")" && cliphist decode "$2" | cliphist -db-path "$1" -max-items 1000000 store',
            "pin", pinDb, entry.key]);
        search.forceActiveFocus();
    }

    Process {
        id: pinEdit
        onExited: code => {
            if (code === 0) pinList.running = true;
            else root.pinError = "could not update pins";
        }
    }
    Process {
        id: pinList
        command: ["sh", "-c", 'if [ -f "$1" ]; then exec cliphist -db-path "$1" -preview-width 4096 list; fi', "pins", root.pinDb]
        running: true
        stdout: StdioCollector {}
        onExited: code => {
            if (code === 0) root.pins = root.parse(stdout.text, true);
            else root.pinError = "could not load pins";
        }
    }
    Process {
        running: true
        command: ["cliphist", "-preview-width", "4096", "list"]
        stdout: StdioCollector {}
        onExited: code => {
            root.historyRows = root.parse(stdout.text, false);
            root.status = code === 0 ? "history is empty" : "could not load history";
            for (const entry of root.historyRows) if (entry.format) root.warmThumbnail(entry);
        }
    }

    function clearHistory(): void {
        if (!historyRows.length || busy || wipe.running) return;
        if (!confirm.running) { confirm.start(); return; }
        confirm.stop();
        wipe.running = true;
    }
    Timer { id: confirm; interval: 3500 }
    Process {
        id: wipe
        command: ["cliphist", "wipe"]
        onExited: code => {
            if (code === 0) {
                search.clear();
                root.historyRows = [];
                root.status = "history cleared";
            } else root.status = "clear failed";
        }
    }

    // Only decode the settled selection. Never put clipboard contents in a command.
    onSelectedChanged: {
        preview = "";
        delay.stop();
        if (selected?.format && !selected.pinned) {
            if (thumbnailReady[selected.key]) {
                preview = "file://" + thumbnailReady[selected.key].split("/").map(encodeURIComponent).join("/");
            } else loadCachedThumbnail(selected);
        } else delay.restart();
    }

    function loadCachedThumbnail(entry): void {
        const path = thumbnailDir + "/" + Qt.md5(entry.key) + ".png";
        if (thumbnailReady[entry.key]) {
            preview = "file://" + thumbnailReady[entry.key].split("/").map(encodeURIComponent).join("/");
            return;
        }
        cachedThumb.key = entry.key;
        cachedThumb.path = path;
        cachedThumb.running = true;
    }
    Process {
        id: cachedThumb
        property string key: ""
        property string path: ""
        command: ["test", "-s", path]
        onExited: code => {
            if (code === 0 && root.selected?.key === key) {
                const next = Object.assign({}, root.thumbnailReady);
                next[key] = path;
                root.thumbnailReady = next;
                root.preview = "file://" + path.split("/").map(encodeURIComponent).join("/");
                delay.stop();
            } else if (code !== 0 && root.selected?.key === key) delay.restart();
        }
    }
    Process {
        id: thumbnailJobs
        property string key: ""
        property string path: ""
        onRunningChanged: {
            if (!running && exitCode === 0) {
                const next = Object.assign({}, root.thumbnailReady);
                next[key] = path;
                root.thumbnailReady = next;
                if (root.selected?.key === key) {
                    root.preview = "file://" + path.split("/").map(encodeURIComponent).join("/");
                    delay.stop();
                }
            }
        }
    }
    Timer {
        id: delay
        interval: 120
        onTriggered: {
            const item = root.selected;
            if (!item?.format || item.pinned || root.preview.startsWith("file://")) return;
            if (decode.running) { restart(); return; }
            decode.key = item.key;
            decode.command = ["sh", "-c",
                'cliphist decode "$1" | magick -limit thread 2 "$2:-[0]" -thumbnail "640x400>" -strip png:- | base64 -w0',
                "thumbnail", item.key, item.format];
            decode.running = true;
        }
    }
    Process {
        id: decode
        property string key
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                if (decode.key === root.selected?.key && !root.preview.startsWith("file://")) {
                    root.preview = text ? "data:image/png;base64," + text : "failed";
                    if (text) root.warmThumbnail(root.selected);
                }
            }
        }
    }

    ColumnLayout {
        id: content
        anchors.fill: parent
        anchors.margins: root.inset
        spacing: Theme.spacingFor("launcher")
        ConsoleHeader {
            id: header
            panelId: "clipboard"
            section: "launcher"
            title: "󰅌  clipboard"
            onDismissed: root.close()
        }
        RowLayout {
            id: searchRow
            DashMono { text: "❯"; color: Theme.primary }
            TextInput {
                id: search
                Layout.fillWidth: true
                font.family: Theme.monoFamily
                font.pixelSize: Theme.fontSizeFor("launcher")
                color: Theme.textOnSurface
                focus: true
                clip: true
                Keys.onPressed: event => {
                    switch (Keybindings.action("Clipboard",event)) {
                    case "pin": root.togglePin(root.selected); break;
                    case "clearHistory": root.clearHistory(); break;
                    case "copy": root.copy(root.selected); break;
                    case "close": root.close(); break;
                    case "previous": list.decrementCurrentIndex(); break;
                    case "next": list.incrementCurrentIndex(); break;
                    }
                }
                DashMono {
                    anchors.fill: parent
                    visible: !search.text
                    text: " search history"
                    color: Theme.outline
                }
            }
        }
        DashRule {}
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: root.sizing === 1 ? root.previewHeight
                : root.expanded ? Math.max(root.rowsHeight, root.previewHeight) : root.rowsHeight
            Behavior on Layout.preferredHeight {
                enabled: root.visible && !root.entering
                NumberAnimation {
                    duration: Theme.animationMs(110, "launcher")
                    easing.type: Easing.OutCubic
                }
            }
            spacing: 12
            ListView {
                id: list
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                keyNavigationWraps: true
                spacing: Theme.launcherRowGap
                boundsBehavior: Flickable.StopAtBounds
                interactive: contentHeight > height
                model: {
                    const query = search.text.trim().toLowerCase();
                    return query ? root.entries.filter(e => e.label.toLowerCase().includes(query)) : root.entries;
                }
                onModelChanged: currentIndex = model.length ? 0 : -1
                delegate: Rectangle {
                    id: row
                    required property int index
                    required property var modelData
                    width: list.width
                    height: Theme.launcherRowHeight
                    color: ListView.isCurrentItem ? Theme.primary : "transparent"
                    Behavior on color { ColorAnimation { duration: Theme.animationMs(85, "launcher") } }
                    DashMono {
                        section: "launcher"
                        anchors.fill: parent
                        anchors.leftMargin: Theme.launcherRowPadding
                        anchors.rightMargin: Theme.launcherRowPadding + (row.modelData.pinnable ? pin.width : 0)
                        verticalAlignment: Text.AlignVCenter
                        text: (row.modelData.format ? "󰋩  " : "󰈙  ") + row.modelData.label
                        color: row.ListView.isCurrentItem ? Theme.textOnPrimary : Theme.textOnSurface
                    }
                    DashMono {
                        id: pin
                        section: "launcher"
                        anchors.right: parent.right
                        height: parent.height
                        width: Math.max(32, Theme.launcherIconSize + 12)
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        visible: row.modelData.pinnable
                        text: row.modelData.pinned ? "󰐃" : "󰤱"
                        color: row.ListView.isCurrentItem ? Theme.textOnPrimary : Theme.primary
                    }
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPositionChanged: list.currentIndex = row.index
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton || (pin.visible && mouse.x >= pin.x))
                                root.togglePin(row.modelData);
                            else root.copy(row.modelData);
                        }
                    }
                }
                DashMono {
                    anchors.centerIn: parent
                    visible: !list.count
                    text: root.entries.length ? "no matches" : root.status
                }
            }
            Item {
                Layout.preferredWidth: root.width * 0.43
                Layout.fillHeight: true
                visible: !!root.selected?.format
                Image {
                    anchors.fill: parent
                    cache: true
                    fillMode: Image.PreserveAspectFit
                    source: root.preview === "failed" ? "" : root.preview
                    asynchronous: true
                }
                DashMono {
                    anchors.centerIn: parent
                    visible: !root.preview || root.preview === "failed"
                    text: root.preview ? "preview unavailable" : "loading…"
                }
            }
        }
        DashRule {}
        RowLayout {
            id: footer
            DashMono {
                Layout.fillWidth: true
                text: root.pinError || (root.status === "clear failed" ? root.status : "")
            }
            DashCommand {
                section: "launcher"
                enabled: root.historyRows.length > 0 && !root.busy
                text: confirm.running ? "[confirm clear]" : "󰆴  clear history"
                onTriggered: root.clearHistory()
            }
        }
    }
}
