import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../services"
import "../components"

ColumnLayout {
    id: picker
    spacing: 8
    readonly property bool apps: Recorder.options.audio !== 6
    readonly property string key: apps ? "apps" : "devices"
    readonly property var chosen: Recorder.options[key] || []
    readonly property var rows: {
        const entries = [];
        const lines = (apps ? appList.stdout.text : deviceList.stdout.text).split("\n");
        for (const line of lines) {
            const fields = line.trim().split("|");
            const name = fields[0].trim();
            if (!name || entries.some(e => e.name === name)) continue;
            entries.push({name, label: apps ? name : fields[1] || name});
        }
        for (const name of chosen)
            if (!entries.some(e => e.name === name)) entries.push({name,label:name+" (inactive)"});
        return entries.sort((a,b) => a.label.localeCompare(b.label));
    }
    function toggle(name) {
        if (!name || /[|\r\n]/.test(name)) return;
        const list = chosen.includes(name) ? chosen.filter(n=>n!==name) : chosen.concat([name]);
        Theme.setOverride("recorder",key,list);
    }
    Process {
        id: appList
        command:["gpu-screen-recorder","--list-application-audio"]
        stdout:StdioCollector {}
    }
    Process {
        id: deviceList
        command:["gpu-screen-recorder","--list-audio-devices"]
        stdout:StdioCollector {}
    }
    function refresh() {
        if (apps) appList.running = true;
        else deviceList.running = true;
    }
    Component.onCompleted: refresh()
    onAppsChanged: Qt.callLater(refresh)
    SettingsSection {
        title: !picker.apps ? "Audio devices" : Recorder.options.audio === 5 ? "Exclude these apps" : "Record these apps"
        subtitle: picker.apps ? "Start playback and refresh to discover apps. Selections persist when apps close."
            : "Choose the exact inputs or outputs to capture."
    }
    RowLayout {
        Layout.fillWidth:true
        TextInput {
            id: nameField
            Layout.fillWidth:true
            Layout.preferredHeight:34
            font.family:Theme.monoFamily
            font.pixelSize:Theme.fontSizeFor("settings")
            color:Theme.textOnSurface
            verticalAlignment:TextInput.AlignVCenter
            clip:true
            selectByMouse:true
            function add() {
                const name = text.trim();
                if (!name || name.includes("|")) return;
                if (!picker.chosen.includes(name)) picker.toggle(name);
                clear();
            }
            onAccepted: add()
            DashMono {
                section:"settings"; anchors.fill:parent
                visible:!nameField.text && !nameField.activeFocus
                verticalAlignment:Text.AlignVCenter
                color:Theme.textOnSurfaceVariant
                text:picker.apps ? "Application name" : "Device ID"
            }
            Rectangle { anchors.bottom:parent.bottom; width:parent.width; height:1; color:Theme.outlineVariant }
        }
        DashCommand { section:"settings"; text:"add"; onTriggered:nameField.add() }
        DashCommand { section:"settings"; text:"refresh"; onTriggered:picker.refresh() }
    }
    Repeater {
        model: picker.rows
        delegate: RowLayout {
            required property var modelData
            Layout.fillWidth:true
            Layout.minimumHeight:30
            DashMono { section:"settings"; text:modelData.label; Layout.fillWidth:true }
            PanelSwitch { checked:picker.chosen.includes(modelData.name); onToggled:picker.toggle(modelData.name) }
        }
    }
}
