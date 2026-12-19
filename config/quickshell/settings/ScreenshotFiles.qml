import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

ColumnLayout {
    spacing: 12
    SettingsSection { title: "Destination"; subtitle: "Use a full path or a folder relative to your home directory." }
    Repeater {
        model: [["screenshotDirectory", "Folder"], ["screenshotFormat", "Filename"]]
        delegate: RowLayout {
            required property var modelData
            Layout.fillWidth: true
            DashMono { section: "settings"; text: modelData[1]; Layout.preferredWidth: 140 }
            TextInput {
                id: field
                Layout.fillWidth: true
                Layout.preferredHeight: 32
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.textOnSurface
                font.family: Theme.monoFamily
                font.pixelSize: Theme.fontSizeFor("settings")
                clip: true
                selectByMouse: true
                Component.onCompleted: text = Theme[modelData[0]]
                onTextEdited: {
                    if (!text.trim()) return;
                    Theme[modelData[0]] = text.trim();
                    Theme.saveAppearance();
                }
                onEditingFinished: text = Theme[modelData[0]]
                onAccepted: focus = false
                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: 1
                    color: field.activeFocus ? Theme.primary : Theme.outlineVariant
                }
            }
        }
    }
    SettingsSection { title: "Filename preview" }
    DashMono {
        section: "settings"
        Layout.fillWidth: true
        color: Theme.primary
        text: Theme.screenshotName(Theme.screenshotFormat, "fullscreen")
    }
    DashMono {
        section: "settings"
        Layout.fillWidth: true
        maximumLineCount: 4
        wrapMode: Text.WordWrap
        text: "%Y-%m-%d  date     %H-%M-%S  time     %L  milliseconds\n{mode}  fullscreen, area or window"
        color: Theme.textOnSurfaceVariant
    }
}
