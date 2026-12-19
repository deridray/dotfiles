import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

ColumnLayout {
    spacing: 10

    SettingsSection { title: "Navigation" }
    RowLayout {
        Layout.fillWidth: true
        DashMono { section: "settings"; text: "button style"; Layout.preferredWidth: 145 }
        ChoiceStrip {
            Layout.fillWidth: true
            choices: ["both", "icons", "labels"]
            selected: ControlService.options.tabStyle ?? 0
            onPicked: i => Theme.setOverride("controlCenter", "tabStyle", i)
        }
    }
    RowLayout {
        Layout.fillWidth: true
        DashMono { section: "settings"; text: "open on"; Layout.preferredWidth: 145 }
        ChoiceStrip {
            Layout.fillWidth: true
            choices: ["last used", "first visible"]
            selected: ControlService.options.firstOnOpen ? 1 : 0
            onPicked: i => Theme.setOverride("controlCenter", "firstOnOpen", i === 1)
        }
    }
    RowLayout {
        Layout.fillWidth: true
        DashMono { section: "settings"; text: "header"; Layout.fillWidth: true }
        PanelSwitch {
            checked: ControlService.options.showHeader !== false
            onToggled: Theme.setOverride("controlCenter", "showHeader", !checked)
        }
    }
    SettingsSection {
        title: "Button order"
        subtitle: "Drag to reorder. Switches choose which buttons appear when the row is visible."
    }
    RowLayout {
        Layout.fillWidth: true
        DashMono { section: "settings"; text: "Hide row when the bar is accessible"; Layout.fillWidth: true }
        PanelSwitch {
            checked: Theme.overrideFor("controlCenter").hideButtons === true
            onToggled: Theme.setOverride("controlCenter", "hideButtons", !checked)
        }
    }
    Item {
        id: list
        Layout.fillWidth: true
        readonly property int step: Math.max(44, Theme.fontSizeFor("settings") + 24)
        implicitHeight: step * ControlService.order.length
        property int moving: -1
        property int target: -1
        property real dragY: 0

        Repeater {
            model: ControlService.order
            delegate: Rectangle {
                id: row
                required property int index
                required property string modelData
                readonly property bool shown: ControlService.configuredTabs.includes(modelData)
                readonly property bool moving: list.moving === index
                readonly property int slot: {
                    if (list.moving < 0) return index;
                    if (index > list.moving && index <= list.target) return index - 1;
                    if (index < list.moving && index >= list.target) return index + 1;
                    return index;
                }
                width: list.width
                height: list.step - 4
                y: moving ? list.dragY : slot * list.step
                z: moving ? 1 : 0
                radius: Math.min(9, Theme.radiusFor("settings"))
                color: moving ? Theme.surfaceContainerHigh : handle.containsMouse ? Theme.surfaceContainer : "transparent"
                border.color: moving ? Theme.primary : "transparent"
                Behavior on y {
                    enabled: !row.moving
                    NumberAnimation { duration: Theme.animationMs(110, "settings"); easing.type: Easing.OutCubic }
                }
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 14
                    DashMono { section: "settings"; text: "⠿"; color: Theme.outline }
                    IconLabel {
                        section: "settings"
                        Layout.fillWidth: true
                        glyph: ControlService.glyphs[row.modelData]
                        text: row.modelData
                        color: row.shown ? Theme.textOnSurface : Theme.outline
                    }
                    PanelSwitch {
                        id: toggle
                        checked: row.shown
                        enabled: !checked || ControlService.configuredTabs.length > 1
                        opacity: enabled ? 1 : 0.45
                        onToggled: ControlService.toggleButton(row.modelData)
                    }
                }
                MouseArea {
                    id: handle
                    width: parent.width - toggle.width - 24
                    height: parent.height
                    hoverEnabled: true
                    preventStealing: true
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    property real offset: 0
                    onPressed: mouse => {
                        offset = mouse.y;
                        list.dragY = row.y;
                        list.target = row.index;
                        list.moving = row.index;
                    }
                    onPositionChanged: mouse => {
                        if (!pressed) return;
                        const top = mapToItem(list, 0, mouse.y).y - offset;
                        list.dragY = Math.max(0, Math.min(list.height - list.step, top));
                        list.target = Math.round(list.dragY / list.step);
                    }
                    onCanceled: list.moving = -1
                    onReleased: {
                        list.moving = -1;
                        ControlService.moveButton(row.index, list.target);
                    }
                }
            }
        }
    }

    DashRule {}
    DashCommand {
        section: "settings"
        text: "reset navigation"
        onTriggered: Theme.updateOverrides("controlCenter", {
            hideButtons: false, tabOrder: ControlService.defaults, hiddenTabs: [], tabStyle: 0, firstOnOpen: false, showHeader: true
        })
    }
}
