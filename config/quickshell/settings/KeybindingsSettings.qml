import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

ColumnLayout {
    id: editor
    required property bool desktop
    property bool recorder: false
    property string group: desktop ? "Desktop" : "Launcher"
    spacing: 10
    Flow {
        visible: !editor.desktop
        Layout.fillWidth: true
        spacing: 12
        Repeater {
            model: Object.keys(Keybindings.groups).filter(key => key !== "Desktop").sort()
            delegate: DashCommand {
                required property string modelData
                section: "settings"
                text: modelData.toLowerCase()
                font.underline: editor.group === modelData
                color: editor.group === modelData ? Theme.primary : Theme.textOnSurfaceVariant
                onTriggered: { editor.group = modelData; Keybindings.error = ""; }
            }
        }
    }
    SettingsSection {
        title: editor.recorder ? "Recorder shortcuts" : editor.group
        subtitle: editor.group === "Desktop" ? "Global MangoWM shortcuts" : "Active inside this panel"
    }
    Text {
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        color: Theme.textOnSurfaceVariant
        font.family: Theme.monoFamily
        font.pixelSize: Theme.fontSizeFor("settings") - 2
        text: "Type a shortcut such as Ctrl+P and press Enter or click Save. Save an empty field to unbind."
            + (editor.group === "Clipboard" ? " Press clear history twice within 3.5 seconds. Pins are kept." : "")
    }
    DashMono { Layout.fillWidth: true; visible: !!text; text: Keybindings.error; color: Theme.error }
    Repeater {
        model: editor.recorder ? Object.keys(Keybindings.recorderActions)
            : Object.keys(Keybindings.groups[editor.group]).filter(id => !editor.desktop || !(id in Keybindings.recorderActions))
        delegate: RowLayout {
            id: row
            required property string modelData
            readonly property string current: Keybindings.binding(editor.group, modelData)
            Layout.fillWidth: true
            spacing: 12
            function save() {
                if (Keybindings.assign(editor.group,modelData,input.text)) {
                    input.text = Qt.binding(() => row.current);
                    editor.forceActiveFocus();
                }
            }
            DashMono {
                section: "settings"
                Layout.fillWidth: true
                text: editor.recorder ? Keybindings.recorderActions[row.modelData] : row.modelData.replace(/([A-Z])/g, " $1").toLowerCase()
            }
            Rectangle {
                Layout.preferredWidth: Math.min(255,editor.width * 0.45)
                implicitHeight: 34
                color: Theme.surfaceContainer
                radius: 6
                border.color: input.activeFocus ? Theme.primary : Theme.outlineVariant
                TextInput {
                    id: input
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    verticalAlignment: TextInput.AlignVCenter
                    selectByMouse: true
                    clip: true
                    font.family: Theme.monoFamily
                    font.pixelSize: Theme.fontSizeFor("settings") - 1
                    color: Theme.textOnSurface
                    text: row.current
                    onAccepted: row.save()
                    Keys.onEscapePressed: { text = Qt.binding(() => row.current); editor.forceActiveFocus(); }
                }
            }
            DashCommand { section: "settings"; text: "save"; enabled: !Keybindings.saving; onTriggered: row.save() }
        }
    }
}
