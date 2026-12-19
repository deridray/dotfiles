pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "DisplayLayout.js" as Layouts

Singleton {
    id: root
    property var original: []
    property var outputs: []
    property int selected: 0
    property string message: ""
    property string draft: ""
    property string baseline: ""
    property int seconds: 0
    property bool saving: false
    readonly property bool busy: query.running || change.running || saving
    readonly property bool editing: !busy && !seconds
    readonly property var current: outputs[selected] ?? null
    readonly property bool dirty: JSON.stringify(outputs) !== JSON.stringify(original)

    function scan() {
        if (!editing) return
        message = ""
        query.running = true
    }
    function edit(fields) {
        if (editing && current) outputs = Layouts.edit(outputs,selected,fields)
    }
    function preview() {
        if (!editing || !dirty || !file.loaded) return
        if (outputs.some((a,i)=>outputs.some((b,j)=>i!==j && Layouts.overlaps(a,b)))) {
            message = "Move the overlapping displays apart first."
            return
        }
        baseline = file.text()
        try { draft = Layouts.rewrite(baseline,outputs,original) }
        catch (err) { message = err.message; return }
        message = ""
        change.rollback = false
        change.exec(Layouts.command(outputs, original))
    }
    function revert() {
        if (!seconds || saving) return
        seconds = 0
        change.rollback = true
        change.exec(Layouts.command(original, outputs))
    }
    function keep() {
        if (!seconds || saving) return
        if (!file.loaded || file.text() !== baseline) {
            message = "Monitor rules changed externally. Scan again."
            revert()
            return
        }
        if (draft === baseline) { seconds = 0; original = outputs; message = "Display settings applied"; return }
        saving = true
        file.setText(draft)
    }
    Timer {
        interval: 1000
        repeat: true
        running: root.seconds > 0 && !root.saving
        onTriggered: {
            if (root.seconds <= 1) root.revert()
            else root.seconds--
        }
    }
    FileView {
        id: file
        path: MangoConfig.directory + "monitors.toml"
        watchChanges: true
        onFileChanged: if (!root.saving) reload()
        onLoadFailed: root.message = "Cannot read monitors.toml"
        onSaved: {
            root.seconds = 0
            root.saving = false
            root.original = root.outputs
            root.message = "Display settings saved"
            reload()
        }
        onSaveFailed: {
            root.saving = false
            root.message = "Could not save monitors.toml"
            root.revert()
            reload()
        }
    }
    Process {
        id: query
        command: ["wlr-randr","--json"]
        stdout: StdioCollector {}
        onExited: code => {
            try {
                if (code) throw Error("Cannot read displays from MangoWM")
                root.original = Layouts.read(JSON.parse(stdout.text))
                root.outputs = root.original
                root.selected = 0
                if (!root.outputs.length) root.message = "No active displays"
            } catch (err) {
                root.original = []
                root.outputs = []
                root.message = err.message
            }
        }
    }
    Process {
        id: change
        property bool rollback: false
        stderr: StdioCollector {}
        onExited: code => {
            if (code) root.message = (rollback ? "Restore failed. " : "Preview failed. ") + stderr.text.trim()
            else if (rollback) root.outputs = root.original
            else root.seconds = 15
        }
    }
}
