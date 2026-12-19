import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"
import "../components"
import "." as Panels

// Settings window shared by the dashboard and shell IPC.
PanelWindow {
    id: root

    property bool open: false
    property bool closing: false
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

    function showPage(id: string): void {
        browser.navigate(id);
        show();
    }

    function show(): void {
        if (open) return;
        open = true;
        closing = false;
        browser.prepare();
        card.enter();
    }

    function close(): void {
        if (!open) return;
        closing = true;
        open = false;
        card.leave();
    }

    function toggle(): void {
        if (open) close();
        else show();
    }

    IpcHandler {
        target: "settings"
        enabled: Quickshell.screens.length === 0
            || (root.targetScreen !== null && Quickshell.screens[0] === root.targetScreen)

        function toggle(): void { root.toggle() }
        function open(): void { root.show() }
        function openTab(tab: string): void {
            browser.navigate(tab);
            root.show();
        }
        function close(): void { root.close() }
    }

    // Click outside to dismiss
    MouseArea {
        anchors.fill: parent
        onClicked: root.close()
    }

    PanelCard {
        id: card
        section: "settings"
        output: root.screen
        centeredMotion: true
        onExitFinished: root.closing = false

        x: island ? islandX : Theme.panelOffset(parent.width - width, Theme.layout.settingsX || 0, Theme.marginFor("settings"))
        y: island ? islandY : Math.round((parent.height - height) / 2)
        width: Math.min(1020, Math.max(0, root.width - 32))
        height: Math.min(720, Math.max(0, root.height - (island ? Theme.barHeight + 16 : 32)))

        focus: root.open
        Keys.onPressed: event => { if (Keybindings.action("Settings",event) === "close") root.close(); }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onClicked: mouse => mouse.accepted = true
            onWheel: wheel => wheel.accepted = true
        }

        Panels.SettingsBrowser {
            id: browser
            anchors.fill: parent
            active: root.open || root.closing
            onDismissed: root.close()
        }
    }
}
