import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: menu
    property bool open: false
    property int selected: 0
    property int pending: -1
    property bool confirmSelected: false
    required property var actions
    required property string headingText
    required property string shortcutGroup
    required property string layerName
    property string headerId: "powerMenu"
    signal activated(string key)
    onActionsChanged: if (selected >= actions.length) selected = 0
    readonly property bool columnMode: Theme.layout.powerDirection === 1
    readonly property bool iconsOnly: Theme.layout.powerLabels === 1
    readonly property bool textOnly: Theme.layout.powerLabels === 2
    readonly property int edge: Theme.layout.powerEdge || 0
    readonly property int unit: Theme.fontSizeFor("powerMenu")

    anchors { top: true; bottom: true; left: true; right: true }
    visible: open || card.reveal > 0
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: layerName
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function runAction(index: int): void {
        if (index < 0 || index >= actions.length) return;
        const action = actions[index];
        if (!action.keepOpen) open = false;
        activated(action.key);
    }

    function choose(index: int): void {
        if (pending >= 0) return;
        if (!actions[index].confirm) runAction(index);
        else {
            selected = index;
            confirmSelected = false;
            pending = index;
        }
    }

    function back(): void {
        if (pending >= 0) pending = -1;
        else open = false;
    }

    onOpenChanged: {
        if (open) {
            selected = 0;
            pending = -1;
            confirmSelected = false;
            card.enter();
            card.forceActiveFocus();
        } else {
            card.leave();
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onClicked: menu.open = false
    }

    PanelCard {
        id: card
        output: menu.screen
        islandId: menu.headerId
        section: "powerMenu"
        readonly property int pad: Math.max(10, Theme.paddingFor(section) * 2)
        readonly property int gap: Theme.spacingFor(section)
        readonly property int margin: Math.max(6, Theme.marginFor(section))
        readonly property int barGap: (menu.edge === (Theme.bottomBar ? 2 : 0)) ? Theme.barHeight : 0
        readonly property int cell: menu.iconsOnly ? menu.unit * 4 : menu.unit * 7
        readonly property int naturalWidth: menu.columnMode ? menu.unit * 19
            : (cell + gap) * menu.actions.length - gap + pad * 2
        width: Math.min(parent.width - 12, Math.max(252, naturalWidth))
        implicitHeight: body.implicitHeight + pad * 2
        x: island ? islandX : Theme.panelOffset(parent.width - width, Theme.layout.powerX || 0, margin)
        y: island ? islandY : Theme.panelOffset(parent.height - height, [1, 0, 2][menu.edge], margin + barGap)
        focus: menu.open
        transformOrigin: menu.edge === 2 ? Item.Bottom : Item.Top

        Keys.onPressed: event => {
            const key = Keybindings.action(menu.shortcutGroup, event);
            if (key === "back") { menu.back(); return; }
            const next = ["next","down","nextTab"].includes(key);
            const prev = ["previous","up","previousTab"].includes(key);
            if (next || prev) {
                if (menu.pending >= 0) menu.confirmSelected = !menu.confirmSelected;
                else menu.selected = (menu.selected + menu.actions.length + (next ? 1 : -1)) % menu.actions.length;
            } else if (key === "select" || key === "confirm") {
                if (!event.isAutoRepeat) {
                    if (menu.pending < 0) menu.choose(menu.selected);
                    else if (menu.confirmSelected) menu.runAction(menu.pending);
                    else menu.back();
                }
            } else return;
            event.accepted = true;
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }
        ColumnLayout {
            id: body
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: card.pad
            spacing: card.gap
            RowLayout {
                id: heading
                visible: menu.pending >= 0 || Theme.headerVisible(menu.headerId)
                Layout.fillWidth: true
                DashMono {
                    section: "powerMenu"
                    Layout.fillWidth: true
                    text: menu.pending >= 0 ? "> " + menu.actions[menu.pending].label + "?"
                        : menu.iconsOnly ? "> " + menu.actions[menu.selected]?.label : "> " + menu.headingText
                    font.bold: true
                    color: Theme.primary
                }
                CloseCommand {
                    section: "powerMenu"
                    backText: menu.pending >= 0 ? "back" : ""
                    onTriggered: menu.back()
                }
            }
            DashRule { visible: heading.visible }
            GridLayout {
                visible: menu.pending < 0
                Layout.fillWidth: true
                columns: menu.columnMode ? 1 : menu.actions.length
                columnSpacing: card.gap
                rowSpacing: card.gap
                Repeater {
                    model: menu.actions
                    delegate: Item {
                        id: action
                        required property int index
                        required property var modelData
                        readonly property bool current: index === menu.selected
                        Accessible.role: Accessible.Button
                        Accessible.name: action.modelData.label
                        Accessible.onPressAction: menu.choose(action.index)
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        implicitHeight: (menu.columnMode || menu.iconsOnly || menu.textOnly) ? menu.unit * 3 : menu.unit * 5
                        Grid {
                            anchors.centerIn: parent
                            columns: menu.columnMode ? 2 : 1
                            spacing: menu.columnMode ? 10 : 3
                            scale: pointer.pressed ? 0.93 : 1
                            Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
                            Text {
                                visible: !menu.textOnly
                                width: menu.columnMode ? menu.unit * 2 : action.width
                                horizontalAlignment: Text.AlignHCenter
                                text: action.modelData.icon
                                font.family: Theme.monoFamily
                                font.pixelSize: menu.columnMode ? menu.unit + 3 : menu.unit * 1.65
                                color: action.current ? Theme.primary : Theme.textOnSurfaceVariant
                                Behavior on color { ColorAnimation { duration: 120 } }
                            }
                            DashMono {
                                section: "powerMenu"
                                visible: !menu.iconsOnly
                                width: menu.columnMode ? menu.unit * 8 : action.width
                                horizontalAlignment: menu.columnMode ? Text.AlignLeft : Text.AlignHCenter
                                fontSizeMode: Text.HorizontalFit
                                minimumPixelSize: 10
                                color: action.current ? Theme.primary : Theme.textOnSurface
                                text: action.modelData.label
                            }
                        }
                        ModuleLine { hovered: false; active: action.current }
                        MouseArea {
                            id: pointer
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPositionChanged: menu.selected = action.index
                            onClicked: menu.choose(action.index)
                        }
                    }
                }
            }
            RowLayout {
                visible: menu.pending >= 0
                Layout.fillWidth: true
                spacing: 12
                DashCommand {
                    section: "powerMenu"
                    text: menu.confirmSelected ? "cancel" : "> cancel"
                    onTriggered: menu.back()
                }
                Item { Layout.fillWidth: true }
                DashCommand {
                    section: "powerMenu"
                    text: (menu.confirmSelected ? "> " : "") + "confirm"
                    onTriggered: if (menu.pending >= 0) menu.runAction(menu.pending)
                }
            }
        }
    }
}
