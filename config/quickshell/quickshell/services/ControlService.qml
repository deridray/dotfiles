pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool open: false
    property string activeTab: "network" // "network" | "bluetooth" | "audio" | "power"
    property string targetScreen: ""

    function openTab(tab: string, screenName: string): void {
        if (tab) activeTab = tab;
        if (screenName !== undefined && screenName !== "") targetScreen = screenName;
        open = true;
    }

    function toggleTab(tab: string, screenName: string): void {
        if (open && activeTab === tab) {
            open = false;
        } else {
            openTab(tab, screenName);
        }
    }

    function toggle(): void {
        open = !open;
    }

    function close(): void {
        open = false;
    }

    IpcHandler {
        target: "control"
        function toggle(): void { root.toggle(); }
        function openTab(tab: string): void { root.openTab(tab, ""); }
        function close(): void { root.close(); }
    }
}
