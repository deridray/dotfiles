import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import "../services"

import "." as Panels

Panels.BarOverlay {
    id: popup

    layerName: "quickshell-tray"
    panel: menuBox
    onDismissed: closeMenu()
    onAnchorItemChanged: if (!anchorItem && open) closeMenu()
    property string headerTitle: ""
    property var rootMenu: null
    property var menuStack: []
    property bool ready: false

    signal closedByPopup()

    readonly property var currentMenu: menuStack.length > 0 ? menuStack[menuStack.length - 1] : rootMenu

    function openFor(item: Item, menuHandle: var, title: string): void {
        anchorItem = item;
        rootMenu = menuHandle;
        headerTitle = title || "";
        menuStack = [];
        ready = false;
        open = true;
        fallbackReadyTimer.restart();
        checkReady();
    }

    function checkReady(): void {
        if (!open || ready) return;
        const vals = opener.children ? opener.children.values : null;
        if (vals && vals.length > 0) {
            showDelayTimer.restart();
        }
    }

    function finishShow(): void {
        if (!open || ready) return;
        fallbackReadyTimer.stop();
        ready = true;
        menuBox.enter();
        menuBox.forceActiveFocus();
    }

    function closeMenu(): void {
        if (!open) return;
        showDelayTimer.stop();
        fallbackReadyTimer.stop();
        for (let i = menuStack.length - 1; i >= 0; i--) {
            if (menuStack[i] && menuStack[i].closed) {
                menuStack[i].closed();
            }
        }
        menuStack = [];
        ready = false;
        open = false;
        menuBox.snap(false);
        rootMenu = null;
        anchorItem = null;
        closedByPopup();
    }

    function pushSubmenu(entry: var): void {
        if (!entry) return;
        if (entry.opened) entry.opened();
        const next = menuStack.slice();
        next.push(entry);
        menuStack = next;
    }

    function popSubmenu(): void {
        if (menuStack.length === 0) return;
        const next = menuStack.slice();
        const popped = next.pop();
        if (popped && popped.closed) popped.closed();
        menuStack = next;
    }

    Timer {
        id: showDelayTimer
        interval: 20
        repeat: false
        onTriggered: popup.finishShow()
    }

    Timer {
        id: fallbackReadyTimer
        interval: 160
        repeat: false
        onTriggered: popup.finishShow()
    }

    visible: open && ready && currentMenu !== null
    QsMenuOpener {
        id: opener
        menu: popup.currentMenu
        onChildrenChanged: popup.checkReady()
    }

    PanelCard {
        id: menuBox
        section: "trayMenu"
        output: popup.screen
        sourceModule: "tray"
        readonly property int inset: Math.max(10, Theme.paddingFor(section) + 4)
        x: popup.panelX
        y: popup.panelY
        width: Math.min(parent.width - 12, Math.max(290, Theme.fontSizeFor(section) * 22))
        implicitHeight: Math.min(460, popup.availableHeight, menuCol.implicitHeight + inset * 2)
        focus: popup.visible
        Keys.onPressed: event => {
            const action = Keybindings.action("Tray",event);
            if (action === "close") popup.menuStack.length ? popup.popSubmenu() : popup.closeMenu();
            else if (action === "back") popup.popSubmenu();
        }

        ColumnLayout {
            id: menuCol
            anchors.fill: parent
            anchors.margins: menuBox.inset
            spacing: 3
            RowLayout {
                id: trayHeader
                visible: Theme.headerVisible("trayMenu") || popup.menuStack.length > 0
                Layout.fillWidth: true
                DashMono {
                    visible: Theme.headerVisible("trayMenu")
                    section: "trayMenu"
                    Layout.fillWidth: true
                    font.bold: true
                    color: Theme.primary
                    text: "> " + (popup.menuStack.length ? popup.currentMenu?.text || "menu" : popup.headerTitle || "tray")
                }
                Panels.CloseCommand {
                    section: "trayMenu"
                    backText: popup.menuStack.length ? "󰁍  back" : ""
                    onTriggered: popup.menuStack.length ? popup.popSubmenu() : popup.closeMenu()
                }
            }
            DashRule { visible: trayHeader.visible }
            Flickable {
                id: scroll
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 0
                implicitHeight: contentHeight
                contentWidth: width
                contentHeight: entries.implicitHeight
                interactive: contentHeight > height
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                Column {
                    id: entries
                    width: scroll.width
                    Repeater {
                        model: opener.children
                        onCountChanged: popup.checkReady()
                        delegate: Item {
                            id: entry
                            required property var modelData
                            readonly property bool separator: !!modelData.isSeparator
                            readonly property bool checked: modelData.checkState === Qt.Checked
                            readonly property bool hasIcon: modelData.buttonType === QsMenuButtonType.None && !!modelData.icon
                            width: entries.width
                            height: separator ? 9 : Math.max(30, Theme.fontSizeFor("trayMenu") + 14)
                            Rectangle {
                                visible: entry.separator
                                anchors.centerIn: parent
                                width: parent.width
                                height: 1
                                color: Theme.outlineVariant
                            }
                            RowLayout {
                                visible: !entry.separator
                                anchors.fill: parent
                                spacing: 10
                                opacity: modelData.enabled ? 1 : 0.5
                                Item {
                                    implicitWidth: 18
                                    implicitHeight: 18
                                    IconImage {
                                        anchors.centerIn: parent
                                        visible: entry.hasIcon
                                        implicitSize: 16
                                        source: entry.hasIcon ? modelData.icon : ""
                                        asynchronous: true
                                    }
                                    Text {
                                        anchors.centerIn: parent
                                        visible: !entry.hasIcon
                                        font.family: Theme.monoFamily
                                        font.pixelSize: Theme.px("trayMenu", 15)
                                        color: entry.checked || mouse.containsMouse ? Theme.primary : Theme.textOnSurfaceVariant
                                        text: {
                                            if (modelData.buttonType === QsMenuButtonType.CheckBox)
                                                return entry.checked ? "󰄲" : "󰄱";
                                            if (modelData.buttonType === QsMenuButtonType.RadioButton)
                                                return entry.checked ? "󰝥" : "󰝦";
                                            return modelData.hasChildren ? "󰉋" : "";
                                        }
                                    }
                                }
                                DashMono {
                                    section: "trayMenu"
                                    Layout.fillWidth: true
                                    text: modelData.text || ""
                                    color: mouse.containsMouse ? Theme.primary : Theme.textOnSurface
                                    Behavior on color { ColorAnimation { duration: 110 } }
                                }
                                Text {
                                    visible: modelData.hasChildren || mouse.containsMouse
                                    text: modelData.hasChildren ? "󰅂" : "󰌑"
                                    color: Theme.primary
                                    font.family: Theme.monoFamily
                                }
                            }
                            MouseArea {
                                id: mouse
                                anchors.fill: parent
                                enabled: !entry.separator && modelData.enabled
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (modelData.hasChildren) popup.pushSubmenu(modelData);
                                    else {
                                        modelData.triggered();
                                        popup.closeMenu();
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    onCurrentMenuChanged: if (scroll) scroll.contentY = 0
}
