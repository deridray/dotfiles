import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

ColumnLayout {
    id: page
    spacing: 9
    property string editing: PowerService.source
    readonly property var profile: Theme.overrideFor("powerManagement")[editing] ?? ({})
    readonly property var minutes: [0, 1, 2, 3, 5, 10, 15, 20, 30, 45, 60, 90, 120, 180, 240, 360, 480, 720, 1440]

    SettingsSection { title: "Power source" }
    ChoiceStrip {
        Layout.fillWidth: true
        glyphs: ["", ""]
        choices: ["charging", "on battery"]
        selected: page.editing === "battery" ? 1 : 0
        onPicked: i => page.editing = i ? "battery" : "charging"
    }
    DashMono {
        section: "settings"
        Layout.fillWidth: true
        text: (PowerService.source === "battery" ? "on battery" : "plugged in")
            + (PowerService.caffeine ? "  ·  caffeine is pausing idle timers" : "  ·  idle timers active")
        color: PowerService.caffeine ? Theme.primary : Theme.textOnSurfaceVariant
    }
    SettingsSection {
        title: page.editing === "battery" ? "Idle timers on battery" : "Idle timers while charging"
        subtitle: "Choose a preset or type minutes. Zero disables the action."
    }
    Repeater {
        model: [["screen", "screen off"], ["lock", "lock"], ["suspend", "suspend"], ["shutdown", "power off"]]
        delegate: RowLayout {
            id: entry
            required property var modelData
            readonly property string key: modelData[0]
            readonly property int minutes: page.profile[key] ?? 0
            Layout.fillWidth: true
            spacing: 14
            DashMono { section: "settings"; text: entry.modelData[1]; Layout.preferredWidth: 108 }
            SettingSlider {
                Layout.fillWidth: true
                from: 0
                to: page.minutes.length - 1
                value: page.minutes.findIndex(v => v >= entry.minutes)
                onEdited: index => PowerService.configure(page.editing, entry.key, page.minutes[index])
            }
            TextInput {
                id: input
                Layout.preferredWidth: 46
                Layout.preferredHeight: 32
                verticalAlignment: TextInput.AlignVCenter
                horizontalAlignment: TextInput.AlignRight
                font.family: Theme.monoFamily
                font.pixelSize: Theme.fontSizeFor("settings")
                color: activeFocus ? Theme.primary : Theme.textOnSurface
                validator: IntValidator { bottom: 0; top: 1440 }
                selectByMouse: true
                text: String(entry.minutes)
                onActiveFocusChanged: if (activeFocus) selectAll()
                onAccepted: focus = false
                onEditingFinished: {
                    if (acceptableInput) PowerService.configure(page.editing, entry.key, Number(text));
                    text = Qt.binding(() => String(entry.minutes));
                }
            }
            DashMono {
                section: "settings"
                Layout.preferredWidth: 48
                text: entry.minutes ? "min" : "off"
                color: Theme.textOnSurfaceVariant
            }
        }
    }
    DashMono {
        section: "settings"
        Layout.fillWidth: true
        visible: !!page.profile.shutdown
        text: "Power off closes apps. Activity during the 30-second countdown cancels it."
        wrapMode: Text.WordWrap
        maximumLineCount: 3
        color: Theme.error
    }
    SettingsSection {
        title: "When the lid closes"
        subtitle: "System uses the default lid action. Caffeine only affects idle timers."
    }
    SettingsSection { title: "Power source" }
    ChoiceStrip {
        Layout.fillWidth: true
        choices: PowerService.lidActions
        selected: Math.max(0, PowerService.lidActions.indexOf(page.profile.lid))
        onPicked: i => PowerService.configure(page.editing, "lid", PowerService.lidActions[i])
    }
    DashMono {
        section: "settings"
        Layout.fillWidth: true
        visible: PowerService.lidFailed || page.profile.lid === "power off"
        text: PowerService.lidFailed ? "Lid control unavailable. Check logind and the lid sensor."
            : "Closing the lid will shut down immediately. Save your work first."
        maximumLineCount: 3
        wrapMode: Text.WordWrap
        color: Theme.error
    }
    DashRule {}
    DashCommand {
        section: "settings"
        text: "reset this profile"
        onTriggered: Theme.clearOverrideKey("powerManagement", page.editing)
    }
}
