import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

ColumnLayout {
    id: editor
    required property string moduleId
    readonly property var options: Theme.overrideFor(moduleId)
    readonly property var previewValues: ({
        time: "21:45", date: "Fri 18 Dec", index: 2, windows: 3, layout: "tile",
        title: "Example track", artist: "Artist", album: "Album", player: "Spotify",
        name: moduleId === "language" ? "english (us)" : moduleId === "bluetooth" ? "Headphones" : "Home Wi-Fi", signal: 72, state: "active", value: moduleId === "language" ? "en" : 72,
        percent: 72, count: 3, initials: "EX", icon: moduleId === "language" ? "" : moduleId === "bluetooth" ? "" : "󰎆"
    })
    readonly property bool visualizer: moduleId === "visualizer"
    readonly property int defaultMaxWidth: visualizer ? 72 : moduleId === "media" ? 196
        : ["network", "bluetooth"].includes(moduleId) ? 140 : moduleId === "tray" ? 100
        : moduleId === "clock" ? 320 : 220
    readonly property string tokens: {
        switch (moduleId) {
        case "recorder": return "{state}  {time}  {icon}";
        case "clock": return "{time}  {date}  {icon}";
        case "workspaces": return "{index}  {windows}  {layout}  {icon}";
        case "media": return "{title}  {artist}  {album}  {player}  {state}  {icon}";
        case "language": return "{value}  {name}  {icon}";
        case "bluetooth": return "{name}  {count}  {state}  {icon}";
        case "network": return "{name}  {signal}  {state}  {icon}";
        case "volume": return "{value}  {percent}  {state}  {icon}";
        case "battery": return "{value}  {percent}  {state}  {icon}";
        case "notifications": return "{count}  {state}  {icon}";
        case "tray": return "{title}  {initials}";
        default: return "{value}  {percent}  {icon}";
        }
    }
    readonly property var fields: {
        if (visualizer) return [];
        switch (moduleId) {
        case "clock":
            return [
                ["timeFormat", "time", ["HH:mm", "HH:mm:ss", "12h", "12h + sec"]],
                ["dateFormat", "date", ["day month", "off", "dd.mm.yyyy", "yyyy-mm-dd"]],
                ["timeFirst", "order", ["date first", "time first"]],
                ["dateCase", "date case", ["lowercase", "as formatted"]]
            ];
        case "workspaces":
            return [["hideLayout", "layout name", ["show", "hide"]]];
        case "bluetooth":
            return [["displayMode", "bluetooth", ["auto", "status", "device", "count"]]];
        case "network":
            return [["displayMode", "network", ["auto", "type", "wi-fi name", "signal %"]]];
        case "tray":
            return [["displayMode", "app labels", ["auto", "initials", "name"]]];
        default:
            return [["displayMode", "layout", ["icon first", "value first", "icon only", "value only"]]];
        }
    }
    spacing: 4

    Repeater {
        model: editor.fields
        delegate: RowLayout {
            id: field
            required property var modelData
            readonly property string key: modelData[0]
            readonly property bool combined: key === "displayMode" && !["network", "bluetooth", "tray"].includes(editor.moduleId)
            Layout.fillWidth: true
            visible: key !== "timeFirst" || editor.options.dateFormat !== 1
            DashMono {
                section: "settings"
                text: field.modelData[1]
                Layout.preferredWidth: 164
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 10
            }
            ChoiceStrip {
                Layout.fillWidth: true
                choices: field.modelData[2]
                preserveCase: field.key === "timeFormat"
                selected: field.combined && !Theme.iconsFor(editor.moduleId) ? 3 : (editor.options[field.key] ?? 0)
                onPicked: i => {
                    if (field.combined) {
                        if (i === 3) {
                            Theme.setOverride(editor.moduleId, "icons", false);
                            return;
                        }
                        Theme.setModuleDisplay(editor.moduleId, i);
                    } else Theme.setOverride(editor.moduleId, field.key, i);
                }
            }
        }
    }
    RowLayout {
        visible: !editor.visualizer
        Layout.fillWidth: true
        DashMono { section: "settings"; text: "icon size"; Layout.preferredWidth: 164 }
        SettingSlider {
            Layout.fillWidth: true
            from: 10; to: 32; stepSize: 1
            value: Theme.iconSizeFor(editor.moduleId)
            onEdited: value => Theme.setOverride(editor.moduleId, "iconSize", value)
        }
        DashMono { section: "settings"; text: Theme.iconSizeFor(editor.moduleId) + " px" }
    }
    RowLayout {
        Layout.fillWidth: true
        DashMono { section: "settings"; text: "accent color"; Layout.preferredWidth: 164 }
        TextInput {
            id: accentInput
            Layout.fillWidth: true
            Layout.preferredHeight: 28
            text: editor.options.accentColor ?? ""
            color: Theme.textOnSurface
            font.family: Theme.monoFamily
            font.pixelSize: Theme.fontSizeFor("settings")
            selectByMouse: true
            onEditingFinished: {
                const value = text.trim();
                if (!value) Theme.clearOverrideKey(editor.moduleId, "accentColor");
                else if (/^#[0-9a-fA-F]{6}$/.test(value)) Theme.setOverride(editor.moduleId, "accentColor", value);
                text = Qt.binding(() => editor.options.accentColor ?? "");
            }
            onAccepted: focus = false
            DashMono {
                anchors.fill: parent
                visible: !accentInput.text
                section: "settings"
                text: "#RRGGBB  ·  blank = theme"
                color: Theme.textOnSurfaceVariant
            }
        }
        Rectangle {
            Layout.preferredWidth: 20
            Layout.preferredHeight: 20
            radius: 5
            color: Theme.accentFor(editor.moduleId)
            border.color: Theme.outlineVariant
        }
    }
    RowLayout {
        visible: editor.moduleId !== "workspaces"
        Layout.fillWidth: true
        DashMono { section: "settings"; text: editor.visualizer ? "width" : "max text width"; Layout.preferredWidth: 164 }
        SettingSlider {
            Layout.fillWidth: true
            from: editor.visualizer ? 48 : 60
            to: editor.visualizer ? 180 : 400
            stepSize: editor.visualizer ? 4 : 10
            value: Theme.maxWidthFor(editor.moduleId, editor.defaultMaxWidth)
            onEdited: value => Theme.setOverride(editor.moduleId, "maxWidth", value)
        }
        DashMono { section: "settings"; text: Theme.maxWidthFor(editor.moduleId, editor.defaultMaxWidth) + " px" }
    }
    RowLayout {
        visible: editor.moduleId === "workspaces"
        Layout.fillWidth: true
        DashMono { section: "settings"; text: "min width"; Layout.preferredWidth: 164 }
        SettingSlider {
            Layout.fillWidth: true
            from: 20; to: 80; stepSize: 2
            value: Number(editor.options.minWidth ?? (Theme.fontSizeFor("workspaces") + 10))
            onEdited: value => Theme.setOverride("workspaces", "minWidth", value)
        }
        DashMono { section: "settings"; text: Number(editor.options.minWidth ?? (Theme.fontSizeFor("workspaces") + 10)) + " px" }
    }
    RowLayout {
        visible: editor.moduleId === "workspaces"
        Layout.fillWidth: true
        DashMono { section: "settings"; text: "window dot"; Layout.preferredWidth: 164 }
        SettingSlider {
            Layout.fillWidth: true
            from: 2; to: 10; stepSize: 1
            value: Number(editor.options.windowDotSize ?? 4)
            onEdited: value => Theme.setOverride("workspaces", "windowDotSize", value)
        }
        DashMono { section: "settings"; text: Number(editor.options.windowDotSize ?? 4) + " px" }
    }
    RowLayout {
        visible: editor.moduleId === "media"
        Layout.fillWidth: true
        DashMono { section: "settings"; text: "control size"; Layout.preferredWidth: 164 }
        SettingSlider {
            Layout.fillWidth: true
            from: 24; to: 48; stepSize: 2
            value: Number(editor.options.controlSize ?? 32)
            onEdited: value => Theme.setOverride("media", "controlSize", value)
        }
        DashMono { section: "settings"; text: Number(editor.options.controlSize ?? 32) + " px" }
    }
    RowLayout {
        visible: editor.moduleId === "media"
        Layout.fillWidth: true
        DashMono { section: "settings"; text: "title scrolling"; Layout.preferredWidth: 164 }
        ChoiceStrip {
            Layout.fillWidth: true
            choices: ["Stepped", "Smooth"]
            selected: editor.options.smoothScroll ? 1 : 0
            onPicked: i => Theme.setOverride("media", "smoothScroll", i === 1)
        }
    }
    RowLayout {
        visible: editor.moduleId === "media"
        Layout.fillWidth: true
        DashMono { section: "settings"; text: "title scroll speed"; Layout.preferredWidth: 164 }
        SettingSlider {
            Layout.fillWidth: true
            from: 1; to: 12; stepSize: 0.25
            value: Theme.mediaScrollSpeed
            onEdited: value => Theme.setOverride("media", "scrollSpeed", value)
        }
        DashMono { section: "settings"; text: Theme.mediaScrollSpeed + " chars/s"; Layout.preferredWidth: 120 }
    }
    RowLayout {
        visible: editor.moduleId === "volume"
        Layout.fillWidth: true
        DashMono { section: "settings"; text: "wheel step"; Layout.preferredWidth: 164 }
        SettingSlider {
            Layout.fillWidth: true
            from: 1; to: 10; stepSize: 1
            value: Number(editor.options.wheelStep ?? 2)
            onEdited: value => Theme.setOverride("volume", "wheelStep", value)
        }
        DashMono { section: "settings"; text: Number(editor.options.wheelStep ?? 2) + "%" }
    }
    DashRule { visible: !editor.visualizer }
    DashMono { visible: !editor.visualizer; section: "settings"; text: "custom format"; color: Theme.primary; font.bold: true }
    TextInput {
        id: templateInput
        visible: !editor.visualizer
        Layout.fillWidth: true
        Layout.preferredHeight: 30
        text: editor.options.format ?? ""
        color: Theme.textOnSurface
        selectionColor: Theme.primary
        font.family: Theme.monoFamily
        font.pixelSize: Theme.fontSizeFor("settings")
        selectByMouse: true
        clip: true
        onEditingFinished: {
            const value = text.trim();
            if (value) Theme.setOverride(editor.moduleId, "format", value);
            else Theme.clearOverrideKey(editor.moduleId, "format");
            text = Qt.binding(() => editor.options.format ?? "");
        }
        onAccepted: focus = false
        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: 1
            color: templateInput.activeFocus ? Theme.primary : Theme.outlineVariant
        }
    }
    Text {
        Layout.fillWidth: true
        visible: !editor.visualizer
        text: "tokens: " + editor.tokens
        color: Theme.textOnSurfaceVariant
        font.family: Theme.monoFamily
        font.pixelSize: Math.max(10, Theme.fontSizeFor("settings") - 2)
        wrapMode: Text.Wrap
        textFormat: Text.PlainText
    }
    DashMono {
        section: "settings"
        Layout.fillWidth: true
        visible: !editor.visualizer
        text: "Leave blank for the built-in format. Changes apply on Enter or focus loss."
        color: Theme.textOnSurfaceVariant
        font.pixelSize: Math.max(10, Theme.fontSizeFor("settings") - 2)
    }
    Rectangle {
        visible: Theme.hasFormat(editor.moduleId)
        Layout.fillWidth: true
        Layout.preferredHeight: 34
        radius: Math.max(5, Theme.radiusFor("settings") * 0.5)
        color: Theme.backgroundFor("settings", Theme.surfaceContainerHigh)
        border.color: Theme.outlineVariant
        DashMono {
            section: "settings"
            anchors.fill: parent
            anchors.margins: 8
            verticalAlignment: Text.AlignVCenter
            text: "preview  " + Theme.formatText(editor.moduleId, editor.previewValues, "")
            color: Theme.primary
        }
    }
    DashCommand {
        section: "settings"
        visible: Theme.hasFormat(editor.moduleId)
        text: "󰑓  reset format"
        onTriggered: {
            Theme.clearOverrideKey(editor.moduleId, "format");
            templateInput.text = Qt.binding(() => editor.options.format ?? "");
        }
    }
    ColumnLayout {
        visible: editor.moduleId === "clock"
        Layout.fillWidth: true
        spacing: 4
        DashMono { section: "settings"; text: "Qt time pattern"; color: Theme.primary }
        TextInput {
            Layout.fillWidth: true
            text: editor.options.timePattern ?? ""
            color: Theme.textOnSurface
            font.family: Theme.monoFamily
            font.pixelSize: Theme.fontSizeFor("settings")
            selectByMouse: true
            onEditingFinished: {
                const value = text.trim();
                if (value) Theme.setOverride("clock", "timePattern", value);
                else Theme.clearOverrideKey("clock", "timePattern");
            }
            onAccepted: focus = false
        }
        DashMono { section: "settings"; text: "Examples: HH:mm, HH:mm:ss, h:mm AP"; color: Theme.textOnSurfaceVariant }
        DashMono { section: "settings"; text: "Qt date pattern"; color: Theme.primary }
        TextInput {
            Layout.fillWidth: true
            text: editor.options.datePattern ?? ""
            color: Theme.textOnSurface
            font.family: Theme.monoFamily
            font.pixelSize: Theme.fontSizeFor("settings")
            selectByMouse: true
            onEditingFinished: {
                const value = text.trim();
                if (value) Theme.setOverride("clock", "datePattern", value);
                else Theme.clearOverrideKey("clock", "datePattern");
            }
            onAccepted: focus = false
        }
        DashMono { section: "settings"; text: "Examples: ddd dd MMM, dd.MM.yyyy"; color: Theme.textOnSurfaceVariant }
    }
}
