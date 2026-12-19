import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

ColumnLayout {
    spacing: 12
    SettingsSection { title: "Image library" }
    RowLayout {
        Layout.fillWidth: true
        DashMono { section: "settings"; text: "directory"; Layout.preferredWidth: 138 }
        TextInput {
            id: wallpaperPath
            Layout.fillWidth: true
            Layout.preferredHeight: 30
            text: Theme.wallpaperDirectory
            color: Theme.textOnSurface
            selectionColor: Theme.primary
            font.family: Theme.monoFamily
            font.pixelSize: Theme.fontSizeFor("settings")
            clip: true
            selectByMouse: true
            onEditingFinished: {
                const path = text.trim();
                if (path) { Theme.wallpaperDirectory = path; Theme.saveAppearance(); }
            }
            onAccepted: focus = false
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: wallpaperPath.activeFocus ? Theme.primary : Theme.outlineVariant
            }
        }
    }
    SettingsSection { title: "Preview layout" }
    RowLayout {
        DashMono { text: "layout"; Layout.preferredWidth: 138 }
        ChoiceStrip {
            Layout.fillWidth: true
            choices: ["grid", "row"]
            selected: Theme.wallpaperLayout === "row" ? 1 : 0
            onPicked: index => { Theme.wallpaperLayout = index ? "row" : "grid"; Theme.saveAppearance(); }
        }
    }
    RowLayout {
        visible: Theme.wallpaperLayout === "grid"
        DashMono { text: "columns"; Layout.preferredWidth: 138 }
        SettingSlider {
            Layout.fillWidth: true
            from: 2; to: 6; stepSize: 1
            value: Theme.wallpaperColumns
            onEdited: value => { Theme.wallpaperColumns = value; Theme.saveAppearance(); }
        }
        DashMono { text: String(Theme.wallpaperColumns) }
    }
    RowLayout {
        DashMono { text: "preview size"; Layout.preferredWidth: 138 }
        SettingSlider {
            Layout.fillWidth: true
            from: 100; to: 240; stepSize: 10
            value: Theme.wallpaperPreviewSize
            onEdited: value => { Theme.wallpaperPreviewSize = value; Theme.saveAppearance(); }
        }
        DashMono { text: Theme.wallpaperPreviewSize + " px" }
    }
    SettingsToggles { entries:[["wallpaper","Show picker header"]] }
}
