import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"
import "." as Panels

// Centered appearance settings panel, opened from the dashboard.
PanelWindow {
    id: root

    property bool open: false
    property bool closing: false
    property real animOpacity: 0.0
    property real animScale: 0.96
    property int activeTab: 0
    property string mangoPage: "appearance"
    property var mangoValues: ({})
    property string expandedElement: ""
    property var targetScreen: null

    anchors {
        top: true
        left: true
        right: true
        bottom: true
    }

    visible: open || closing
    color: "transparent"
    screen: targetScreen

    WlrLayershell.namespace: "quickshell-settings"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore

    function show(): void {
        if (open) return;
        closing = false;
        closeAnim.stop();
        animOpacity = 0.0;
        animScale = 0.96;
        open = true;
        enterAnim.restart();
    }

    function close(): void {
        if (!open) return;
        open = false;
        closing = true;
        closeAnim.restart();
    }

    function toggle(): void {
        if (open) close();
        else show();
    }

    onOpenChanged: {
        if (open) {
            expandedElement = "";
            flick.contentY = 0;
        }
    }

    onActiveTabChanged: {
        if (flick) flick.contentY = 0;
    }

    IpcHandler {
        target: "settings"
        enabled: Quickshell.screens.length === 0
            || (root.targetScreen !== null && Quickshell.screens[0] === root.targetScreen)

        function toggle(): void { root.toggle() }
        function open(): void { root.show() }
        function openTab(tab: string): void {
            root.activeTab = tab === "mango" ? 6 : tab === "lock" ? 5 : tab === "launcher" ? 4 : tab === "layout" ? 3 : tab === "bar" ? 2 : (tab === "elements" ? 1 : 0);
            root.show();
        }
        function close(): void { root.close() }
    }

    ParallelAnimation {
        id: enterAnim
        NumberAnimation {
            target: root
            property: "animOpacity"
            from: 0.0
            to: 1.0
            duration: 170
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: root
            property: "animScale"
            from: 0.96
            to: 1.0
            duration: 210
            easing.type: Easing.OutCubic
        }
    }

    ParallelAnimation {
        id: closeAnim
        NumberAnimation {
            target: root
            property: "animOpacity"
            to: 0.0
            duration: 120
            easing.type: Easing.InQuad
        }
        NumberAnimation {
            target: root
            property: "animScale"
            to: 0.97
            duration: 120
            easing.type: Easing.InQuad
        }
        onFinished: root.closing = false
    }

    // Click outside to dismiss
    MouseArea {
        anchors.fill: parent
        onClicked: root.close()
    }

    Rectangle {
        id: card

        x: Theme.panelOffset(parent.width - width, Theme.layout.settingsX || 0, Theme.marginFor("settings"))
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(620, Math.max(360, root.width - 80))
        height: Math.min(600, Math.max(360, root.height - 100))
        radius: Theme.radiusFor("settings") * 1.5
        color: Theme.backgroundFor("settings", Theme.surface)
        opacity: root.animOpacity
        scale: root.animScale
        transformOrigin: Item.Center
        border.width: 1
        border.color: Theme.backgroundFor("settings", Theme.outlineVariant)

        focus: root.open
        Keys.onEscapePressed: root.close()

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onClicked: mouse => mouse.accepted = true
            onWheel: wheel => wheel.accepted = true
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.max(12, Theme.paddingFor("settings") * 2)
            spacing: 8

            Panels.ConsoleHeader {
                section: "settings"
                title: "settings"
                onDismissed: root.close()
            }
            ChoiceStrip {
                Layout.fillWidth: true
                choices: ["󰒓  global", "󰆧  elements", "󰍜  bar", "󰕰  layout", "󰀻  launcher", "󰌾  lock", "󰖲  mango"]
                selected: root.activeTab
                onPicked: index => root.activeTab = index
            }

            Flickable {
                id: flick
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                contentWidth: width
                contentHeight: page.implicitHeight
                interactive: contentHeight > height
                Loader {
                    id: page
                    width: flick.width
                    active: root.open || root.closing
                    sourceComponent: [globalPage, elementsPage, barPage, layoutPage, launcherPage, layoutPage, mangoPageComponent][root.activeTab]
                }
            }
        }
    }

    Component {
        id: globalPage
        ColumnLayout {
            spacing: 12
            Panels.AppearanceEditor {}
            DashRule {}
            DashMono { section: "settings"; text: "wallpaper picker"; color: Theme.primary }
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
            DashRule {}
            RowLayout {
                DashMono { text: "global animation speed"; Layout.preferredWidth: 170 }
                SettingSlider {
                    Layout.fillWidth: true
                    from: 0.25; to: 2.5; stepSize: 0.05
                    value: Theme.globalAnimationSpeed
                    onEdited: value => Theme.setAnimationSpeed("global", value)
                }
                DashMono { text: Math.round(Theme.globalAnimationSpeed * 100) + "%" }
            }
            DashMono {
                section: "settings"
                Layout.fillWidth: true
                color: Theme.textOnSurfaceVariant
                text: "Panel fonts can be changed under elements."
            }
        }
    }

    Component {
        id: elementsPage
        ColumnLayout {
            spacing: 4
            RowLayout {
                Layout.fillWidth: true
                DashMono { section: "settings"; text: "overrides"; Layout.fillWidth: true }
                DashCommand { section: "settings"; text: "clear all"; onTriggered: Theme.clearAllOverrides() }
            }
            DashRule {}
            Repeater {
                model: Theme.elements
                delegate: ColumnLayout {
                    id: entry
                    required property var modelData
                    readonly property string key: modelData.id
                    readonly property bool expanded: root.expandedElement === key
                    Layout.fillWidth: true
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        DashCommand {
                            section: "settings"
                            Layout.fillWidth: true
                            text: (entry.expanded ? "  " : "  ") + entry.modelData.label.toLowerCase()
                            onTriggered: root.expandedElement = entry.expanded ? "" : entry.key
                        }
                        DashMono {
                            section: "settings"
                            text: (Theme.hasOverride(entry.key) ? "* " : "") + Theme.fontSizeFor(entry.key) + " px"
                                + (Theme.isNestedElement(entry.key) ? "" : "   " + Math.round(Theme.opacityForSetting(entry.key) * 100) + "%")
                            color: Theme.textOnSurfaceVariant
                        }
                    }
                    RowLayout {
                        visible: entry.expanded
                        Layout.fillWidth: true
                        Layout.leftMargin: 18
                        DashMono { text: "animation speed"; Layout.preferredWidth: 130 }
                        SettingSlider {
                            Layout.fillWidth: true
                            from: 0.25; to: 2.5; stepSize: 0.05
                            value: Number(Theme.overrideFor(entry.key).animationSpeed ?? 1.0)
                            onEdited: value => Theme.setAnimationSpeed(entry.key, value)
                        }
                        DashMono {
                            text: Math.round(Number(Theme.overrideFor(entry.key).animationSpeed ?? 1.0) * 100) + "%"
                        }
                    }
                    Loader {
                        Layout.fillWidth: true
                        Layout.leftMargin: 18
                        active: entry.expanded
                        visible: active
                        sourceComponent: Component { Panels.AppearanceEditor { target: entry.key } }
                    }
                }
            }
        }
    }

    Component {
        id: launcherPage
        Panels.LauncherSizing {}
    }

    Component {
        id: barPage
        ColumnLayout {
            spacing: 6
            RowLayout {
                Layout.fillWidth: true
                DashMono { section: "settings"; text: "workspaces"; Layout.preferredWidth: 138 }
                ChoiceStrip {
                    Layout.fillWidth: true
                    choices: ["numbers", "icons", "dots", "letters"]
                    selected: Theme.workspaceMarker
                    onPicked: i => Theme.setWorkspaceMarker(i)
                }
            }
            RowLayout {
                Layout.fillWidth: true
                DashMono { section: "settings"; text: "window dots"; Layout.preferredWidth: 138 }
                ChoiceStrip {
                    Layout.fillWidth: true
                    choices: ["show", "hide"]
                    selected: Theme.overrideFor("workspaces").windowDots === false ? 1 : 0
                    onPicked: index => Theme.setOverride("workspaces", "windowDots", index === 0)
                }
            }
            RowLayout {
                Layout.fillWidth: true
                DashMono { section: "settings"; text: "workspace gap"; Layout.preferredWidth: 138 }
                SettingSlider {
                    Layout.fillWidth: true
                    from: 0
                    to: 24
                    value: Theme.spacingFor("workspaces")
                    onEdited: v => Theme.setOverride("workspaces", "spacing", v)
                }
                DashMono {
                    section: "settings"
                    Layout.preferredWidth: 70
                    horizontalAlignment: Text.AlignRight
                    text: Theme.spacingFor("workspaces") + " px"
                    color: Theme.textOnSurfaceVariant
                }
            }
            DashRule {}
            RowLayout {
                Layout.fillWidth: true
                DashMono { section: "settings"; text: "drag modules to arrange"; Layout.fillWidth: true }
                DashCommand { section: "settings"; text: "󰑓  reset bar"; onTriggered: Theme.resetBarModules() }
            }
            Panels.ModuleOrder { viewport: flick }
            DashRule {}
            DashMono {
                section: "settings"
                text: Theme.disabledBarModules().length ? "available" : "all modules enabled"
                color: Theme.textOnSurfaceVariant
            }
            Repeater {
                model: Theme.disabledBarModules()
                delegate: DashCommand {
                    required property string modelData
                    section: "settings"
                    text: "+ " + Theme.barModuleLabel(modelData).toLowerCase()
                    onTriggered: Theme.setBarModuleEnabled(modelData, true)
                }
            }
        }
    }


    Component {
        id: mangoPageComponent
        ColumnLayout {
            spacing: 10
            DashMono { text: "> mango appearance"; color: Theme.primary; font.bold: true }
            ChoiceStrip {
                Layout.fillWidth: true
                choices: ["appearance", "rules"]
                selected: root.mangoPage === "rules" ? 1 : 0
                onPicked: root.mangoPage = index ? "rules" : "appearance"
            }
            Loader {
                Layout.fillWidth: true
                sourceComponent: root.mangoPage === "rules" ? mangoRulesPage : mangoAppearancePage
            }
        }
    }

    Component {
        id: mangoAppearancePage
        ColumnLayout {
            spacing: 8
            Repeater {
                model: [
                    ["blur", "Blur", 0, 1, 1, true],
                    ["blur_layer", "Layer blur", 0, 1, 1, true],
                    ["focused_opacity", "Focused opacity", 0.1, 1, 0.05, false],
                    ["unfocused_opacity", "Unfocused opacity", 0.1, 1, 0.05, false],
                    ["border_radius", "Corner radius", 0, 32, 1, false],
                    ["shadows", "Shadows", 0, 1, 1, true],
                    ["layer_shadows", "Layer shadows", 0, 1, 1, true],
                    ["animations", "Animations", 0, 1, 1, true],
                    ["layer_animations", "Layer animations", 0, 1, 1, true],
                    ["animation_duration_open", "Open duration", 0, 1000, 10, false],
                    ["animation_duration_close", "Close duration", 0, 1000, 10, false]
                ]
                delegate: RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    DashMono { Layout.preferredWidth: 180; text: modelData[1].toLowerCase() }
                    ChoiceStrip {
                        visible: modelData[5]
                        Layout.fillWidth: true
                        choices: ["off", "on"]
                        selected: Number(root.mangoValues[modelData[0]] || 0) ? 1 : 0
                        onPicked: root.writeMangoValue(modelData[0], index)
                    }
                    SettingSlider {
                        visible: !modelData[5]
                        Layout.fillWidth: true
                        from: modelData[2]; to: modelData[3]; stepSize: modelData[4]
                        value: Number(root.mangoValues[modelData[0]] ?? modelData[2])
                        onEdited: v => root.writeMangoValue(modelData[0], v)
                    }
                    DashMono {
                        visible: !modelData[5]
                        text: Number(root.mangoValues[modelData[0]] ?? modelData[2]).toFixed(modelData[4] < 1 ? 2 : 0)
                    }
                }
            }
            RowLayout {
                DashMono { text: "sync Mango radius to QuickShell"; Layout.fillWidth: true }
                ChoiceStrip {
                    Layout.preferredWidth: 130
                    choices: ["off", "on"]
                    selected: Theme.mangoRadiusSync ? 1 : 0
                    onPicked: {
                        Theme.mangoRadiusSync = index === 1;
                        if (Theme.mangoRadiusSync)
                            Theme.globalRadius = Number(root.mangoValues.border_radius || 0);
                        Theme.saveAppearance();
                    }
                }
            }
            DashMono { text: "Mango reloads this file automatically."; color: Theme.textOnSurfaceVariant }
        }
    }

    Component {
        id: mangoRulesPage
        ColumnLayout {
            spacing: 8
            DashMono { text: "window rules · app_id = value"; color: Theme.textOnSurfaceVariant }
            TextEdit {
                id: rulesEditor
                Layout.fillWidth: true
                Layout.preferredHeight: 320
                text: root.mangoValues.rules || ""
                color: Theme.textOnSurface
                font.family: Theme.monoFamily
                font.pixelSize: 12
                wrapMode: TextEdit.NoWrap
                selectByMouse: true
                onTextChanged: root.mangoValues.rules = text
            }
            DashCommand {
                text: "save window rules"
                onTriggered: root.writeMangoRules(rulesEditor.text)
            }
        }
    }

    function readMangoAppearance() {
        mangoReadProc.running = true;
        rulesReadProc.running = true;
    }
    function writeMangoValue(key: string, value: real) {
        mangoWriteProc.command = ["python", Quickshell.shellPath("mango-config.py"), "set", key, String(value)];
        mangoWriteProc.running = true;
        mangoReadDelay.restart();
    }
    function writeMangoRules(value: string) {
        mangoWriteProc.command = ["python", Quickshell.shellPath("mango-config.py"), "rules"];
        mangoWriteProc.stdin.write(value);
        mangoWriteProc.running = true;
        mangoReadDelay.restart();
    }
    Process {
        id: mangoReadProc
        command: ["python", Quickshell.shellPath("mango-config.py"), "get"]
        stdout: StdioCollector { waitForEnd: true; onStreamFinished: { try { root.mangoValues = JSON.parse(text); if (Theme.mangoRadiusSync && root.mangoValues.border_radius !== undefined) Theme.globalRadius = Number(root.mangoValues.border_radius) } catch(e) {} } }
    }
    Process {
        id: rulesReadProc
        command: ["python", Quickshell.shellPath("mango-config.py"), "get-rules"]
        stdout: StdioCollector { waitForEnd: true; onStreamFinished: root.mangoValues.rules = text }
    }
    Process { id: mangoWriteProc }
    Timer { id: mangoReadDelay; interval: 160; onTriggered: root.readMangoAppearance() }
    Component.onCompleted: root.readMangoAppearance()

    Component {
        id: layoutPage
        ColumnLayout {
            spacing: 10
            Repeater {
                id: options
                model: root.activeTab === 5 ? Theme.lockOptions : Theme.layoutOptions
                delegate: RowLayout {
                    id: setting
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 8
                    DashMono {
                        section: "settings"
                        Layout.preferredWidth: Math.min(210, flick.width * 0.36)
                        text: setting.modelData.label.toLowerCase()
                        fontSizeMode: Text.HorizontalFit
                        minimumPixelSize: 10
                    }
                    ChoiceStrip {
                        Layout.fillWidth: true
                        choices: setting.modelData.choices
                        selected: Theme.layout[setting.modelData.key] || 0
                        onPicked: i => Theme.setLayout(setting.modelData.key, i)
                    }
                }
            }
            DashRule {}
            DashCommand {
                section: "settings"
                text: root.activeTab === 5 ? "󰑓  reset lock screen" : "󰑓  reset layout"
                onTriggered: {
                    const next = Object.assign({}, Theme.layout);
                    for (const option of options.model) delete next[option.key];
                    Theme.layout = next;
                    Theme.saveAppearance();
                }
            }
        }
    }
}
