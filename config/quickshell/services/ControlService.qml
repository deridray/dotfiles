pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property var options: Theme.overrideFor("controlCenter")
    readonly property var defaults: ["network", "bluetooth", "audio", "power"]
    readonly property var glyphs: ({network: "", bluetooth: "", audio: "", power: ""})
    readonly property var order: {
        const saved = options.tabOrder;
        if (!Array.isArray(saved)) return defaults;
        const ids = saved.filter((id, i) => defaults.includes(id) && saved.indexOf(id) === i);
        return ids.concat(defaults.filter(id => !ids.includes(id)));
    }
    readonly property var tabs: options.hideButtons === true && (!Theme.islandFor("controlCenter") || Theme.keepBarFor("controlCenter"))
        ? [] : configuredTabs
    readonly property var configuredTabs: {
        const hidden = options.hiddenTabs;
        if (!Array.isArray(hidden)) return order;
        const shown = order.filter(id => !hidden.includes(id));
        return shown.length ? shown : [order[0]];
    }

    function moveButton(from: int, to: int): void {
        if (from === to || from < 0 || to < 0 || from >= order.length || to >= order.length) return;
        const next = order.slice();
        next.splice(to, 0, next.splice(from, 1)[0]);
        Theme.setOverride("controlCenter", "tabOrder", next);
    }

    function toggleButton(id: string): void {
        if (configuredTabs.length === 1 && configuredTabs[0] === id) return;
        const hidden = order.filter(key => key === id ? configuredTabs.includes(key) : !configuredTabs.includes(key));
        Theme.setOverride("controlCenter", "hiddenTabs", hidden);
    }

    property bool open: false
    readonly property var moduleTabs: ({ volume: "audio", network: "network", bluetooth: "bluetooth", battery: "power" })
    property string sourceModule: ""
    property string activeTab: ""
    property string targetScreen: ""

    function openTab(tab: string, screenName: string): void {
        // A bar shortcut can still open a page whose navigation button is hidden.
        if (defaults.includes(tab)) activeTab = tab;
        else if (options.firstOnOpen || !configuredTabs.includes(activeTab)) activeTab = configuredTabs[0];
        sourceModule = Object.keys(moduleTabs).find(id => moduleTabs[id] === activeTab) ?? "";
        if (screenName !== undefined && screenName !== "") targetScreen = screenName;
        open = true;
        NotifService.panelOpen = false;
    }

    function toggleTab(tab: string, screenName: string): void {
        if (open && activeTab === tab) {
            open = false;
        } else {
            openTab(tab, screenName);
        }
    }

    function toggle(): void {
        if (open) close();
        else openTab("", "");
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
