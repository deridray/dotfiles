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
    readonly property var actions: [
        { key: "lock", label: "lock", icon: "󰌾" },
        { key: "suspend", label: "suspend", icon: "󰒲" },
        { key: "logout", label: "log out", icon: "󰍃" },
        { key: "reboot", label: "restart", icon: "󰜉" },
        { key: "poweroff", label: "power off", icon: "󰐥" }
    ]
    readonly property bool columnMode: Theme.layout.powerDirection === 1
    readonly property bool iconsOnly: Theme.layout.powerLabels === 1
    readonly property bool textOnly: Theme.layout.powerLabels === 2
    readonly property int edge: Theme.layout.powerEdge || 0
    readonly property int unit: Theme.fontSizeFor("powerMenu")

    anchors { top: true; bottom: true; left: true; right: true }
    visible: open
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell-power"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function runAction(index: int): void {
        if (index < 0 || index >= actions.length) return;
        open = false;
        Quickshell.execDetached(["bash", Quickshell.shellPath("session-action.sh"), actions[index].key]);
    }

    function choose(index: int): void {
        if (pending >= 0) return;
        if (index === 0) runAction(index);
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
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onClicked: menu.open = false
    }

    PanelCard {
        id: card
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
        x: Theme.panelOffset(parent.width - width, Theme.layout.powerX || 0, margin)
        y: Theme.panelOffset(parent.height - height, [1, 0, 2][menu.edge], margin + barGap)
        focus: menu.open
        transformOrigin: menu.edge === 2 ? Item.Bottom : Item.Top

        Keys.onEscapePressed: menu.back()
        Keys.onPressed: event => {
            const key = event.key;
            const next = key === Qt.Key_Right || key === Qt.Key_Down || key === Qt.Key_Tab;
            const prev = key === Qt.Key_Left || key === Qt.Key_Up || key === Qt.Key_Backtab;
            if (next || prev) {
                if (menu.pending >= 0) menu.confirmSelected = !menu.confirmSelected;
                else menu.selected = (menu.selected + menu.actions.length + (next ? 1 : -1)) % menu.actions.length;
            } else if (key === Qt.Key_Return || key === Qt.Key_Enter || key === Qt.Key_Space) {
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
                Layout.fillWidth: true
                DashMono {
                    section: "powerMenu"
                    Layout.fillWidth: true
                    text: menu.pending >= 0 ? "> " + menu.actions[menu.pending].label + "?"
                        : menu.iconsOnly ? "> " + menu.actions[menu.selected].label : "> session"
                    font.bold: true
                    color: Theme.primary
                }
                DashCommand {
                    section: "powerMenu"
                    text: menu.pending >= 0 ? "[esc] back" : "[esc] close"
                    onTriggered: menu.back()
                }
            }
            DashRule {}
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
