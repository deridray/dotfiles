import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: root
    signal dismissed()
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell-clipboard"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    property var entries: []
    property string status: "loading…"
    readonly property var selected: list.model[list.currentIndex] ?? null
    property string preview: ""

    function parse(data) {
        const rows = [];
        for (const line of data.split("\n")) {
            const match = /^(\d+)\t(.*)$/.exec(line);
            if (!match) continue;
            const image = /^\[\[ binary data .* (png|jpg|jpeg|webp|gif|bmp) (\d+x\d+) \]\]$/i.exec(match[2]);
            rows.push({ key: match[1], format: image ? image[1].toLowerCase() : "",
                        label: image ? image[1].toUpperCase() + "  " + image[2] : match[2] });
        }
        entries = rows;
        status = "history is empty";
    }

    function copy(entry) {
        if (!entry || wipe.running) return;
        Quickshell.execDetached(["sh", "-c", 'cliphist decode "$1" | wl-copy', "copy", entry.key]);
        dismissed();
    }

    Process {
        running: true
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: root.parse(text)
        }
        onExited: code => { if (code !== 0) root.status = "could not load history" }
    }

    Timer { id: confirm; interval: 3500 }
    Process {
        id: wipe
        command: ["cliphist", "wipe"]
        onExited: code => {
            if (code === 0) {
                search.clear();
                root.entries = [];
                root.status = "history cleared";
            } else root.status = "clear failed";
        }
    }

    // Only decode the settled selection. Never put clipboard contents in a command.
    onSelectedChanged: {
        preview = "";
        delay.restart();
    }
    Timer {
        id: delay
        interval: 120
        onTriggered: {
            const item = root.selected;
            if (!item?.format) return;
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
                if (decode.key === root.selected?.key)
                    root.preview = text ? "data:image/png;base64," + text : "failed";
            }
        }
    }

    MouseArea { anchors.fill: parent; onClicked: root.dismissed() }
    PanelCard {
        id: card
        section: "launcher"
        anchors.centerIn: parent
        width: Math.min(parent.width - 24, Math.max(540, Theme.launcherWidth))
        height: Math.min(parent.height - 24, 480)
        Component.onCompleted: { enter(); search.forceActiveFocus() }
        MouseArea { anchors.fill: parent }
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 10
            ConsoleHeader {
                section: "launcher"
                title: "󰅌  clipboard"
                onDismissed: root.dismissed()
            }
            RowLayout {
                DashMono { text: "❯"; color: Theme.primary }
                TextInput {
                    id: search
                    Layout.fillWidth: true
                    font.family: Theme.monoFamily
                    font.pixelSize: Theme.fontSizeFor("launcher")
                    color: Theme.textOnSurface
                    focus: true
                    clip: true
                    Keys.onEscapePressed: root.dismissed()
                    Keys.onUpPressed: list.decrementCurrentIndex()
                    Keys.onDownPressed: list.incrementCurrentIndex()
                    onAccepted: root.copy(root.selected)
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
                Layout.fillHeight: true
                spacing: 12
                ListView {
                    id: list
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    keyNavigationWraps: true
                    spacing: 3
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
                        height: Math.max(36, Theme.launcherRowHeight)
                        color: ListView.isCurrentItem ? Qt.alpha(Theme.primary, 0.14) : "transparent"
                        DashMono {
                            section: "launcher"
                            anchors.fill: parent
                            anchors.margins: 8
                            verticalAlignment: Text.AlignVCenter
                            text: (row.modelData.format ? "󰋩  " : "󰈙  ") + row.modelData.label
                            color: row.ListView.isCurrentItem ? Theme.primary : Theme.textOnSurface
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPositionChanged: list.currentIndex = row.index
                            onClicked: root.copy(row.modelData)
                        }
                    }
                    DashMono {
                        anchors.centerIn: parent
                        visible: !list.count
                        text: root.entries.length ? "no matches" : root.status
                    }
                }
                Item {
                    Layout.preferredWidth: card.width * 0.43
                    Layout.fillHeight: true
                    visible: !!root.selected?.format
                    Image {
                        anchors.fill: parent
                        cache: false
                        fillMode: Image.PreserveAspectFit
                        source: root.preview === "failed" ? "" : root.preview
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
                DashMono {
                    Layout.fillWidth: true
                    text: root.status === "clear failed" ? root.status : "[↑↓] select  [enter] copy"
                }
                DashCommand {
                    section: "launcher"
                    enabled: root.entries.length > 0 && !wipe.running
                    text: confirm.running ? "[confirm clear]" : "󰆴  clear history"
                    onTriggered: {
                        if (!confirm.running) { confirm.start(); return; }
                        confirm.stop();
                        wipe.running = true;
                    }
                }
            }
        }
    }
}
