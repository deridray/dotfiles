import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"
import "." as Panels

PanelWindow {
    id: bar

    property bool dashboardOpen: false
    readonly property string screenName: bar.screen ? bar.screen.name : ""
    readonly property bool isPrimaryScreen: Quickshell.screens.length === 0 || (bar.screen && Quickshell.screens[0] === bar.screen)
    readonly property bool showNotifCenter: NotifService.panelOpen && isPrimaryScreen
    readonly property bool showControlCenter: ControlService.open
        && ((ControlService.targetScreen !== "" && ControlService.targetScreen === screenName)
            || (ControlService.targetScreen === "" && isPrimaryScreen))

    function moduleComponent(id: string): Component {
        if (id === "workspaces") return workspacesComponent;
        if (id === "media") return mediaComponent;
        if (id === "clock") return clockComponent;
        if (id === "tray") return trayComponent;
        if (id === "network") return networkComponent;
        if (id === "volume") return volumeComponent;
        if (id === "battery") return batteryComponent;
        if (id === "notifications") return notificationsComponent;
        if (id === "cpu") return cpuComponent;
        if (id === "ram") return ramComponent;
        if (id === "gpu") return gpuComponent;
        return null;
    }

    Component { id: workspacesComponent; WorkspacesModule { screenName: bar.screenName } }
    Component {
        id: clockComponent
        ClockModule {
            dashboardOpen: bar.dashboardOpen
            onClicked: bar.toggleDashboard()
        }
    }
    Component { id: mediaComponent; Panels.MediaModule { onDashboardRequested: bar.toggleDashboard() } }
    Component { id: trayComponent; TrayModule { targetScreen: bar.screen } }
    Component {
        id: notificationsComponent
        NotificationsModule {
            panelOpen: bar.showNotifCenter
            onToggleRequested: bar.toggleNotifCenter()
        }
    }
    Component {
        id: networkComponent
        NetworkModule {
            controlOpen: bar.showControlCenter && ControlService.activeTab === "network"
            onOpenNetworkControl: bar.openControlTab("network")
        }
    }
    Component {
        id: volumeComponent
        VolumeModule {
            controlOpen: bar.showControlCenter && ControlService.activeTab === "audio"
            onOpenAudioControl: bar.openControlTab("audio")
        }
    }
    Component {
        id: batteryComponent
        BatteryModule {
            controlOpen: bar.showControlCenter && ControlService.activeTab === "power"
            onOpenPowerControl: bar.openControlTab("power")
        }
    }
    Component {
        id: cpuComponent
        StatModule {
            metric: "cpu"
            glyph: "󰻠"
            accent: Theme.primary
            percentValue: SystemStats.cpuUsage
        }
    }
    Component {
        id: ramComponent
        StatModule {
            metric: "ram"
            glyph: "󰍛"
            accent: Theme.primary
            percentValue: SystemStats.ramPercent
        }
    }
    Component {
        id: gpuComponent
        StatModule {
            metric: "gpu"
            glyph: "󰢮"
            accent: Theme.primary
            percentValue: SystemStats.gpuAvailable ? SystemStats.gpuUsage : -1
        }
    }

    anchors {
        top: !Theme.bottomBar
        bottom: Theme.bottomBar
        left: true
        right: true
    }

    implicitHeight: Theme.barHeight
    color: "transparent"

    WlrLayershell.namespace: "quickshell-bar"
    WlrLayershell.layer: WlrLayer.Top

    Timer {
        id: dashboardCooldown
        interval: 180
        repeat: false
    }

    Timer {
        id: notifCooldown
        interval: 180
        repeat: false
    }

    Timer {
        id: controlCooldown
        interval: 180
        repeat: false
    }

    function toggleDashboard(): void {
        if (dashboardOpen) {
            dashboardOpen = false;
        } else if (!dashboardCooldown.running) {
            NotifService.panelOpen = false;
            ControlService.close();
            dashboardOpen = true;
        }
    }

    function toggleNotifCenter(): void {
        if (NotifService.panelOpen) {
            NotifService.panelOpen = false;
        } else if (!notifCooldown.running) {
            dashboardOpen = false;
            ControlService.close();
            NotifService.panelOpen = true;
        }
    }

    function openControlTab(tab: string): void {
        if (ControlService.open && ControlService.activeTab === tab) {
            ControlService.close();
        } else if (!controlCooldown.running) {
            dashboardOpen = false;
            NotifService.panelOpen = false;
            ControlService.openTab(tab, screenName);
        }
    }

    Item {
        id: barRoot
        anchors.fill: parent
        Rectangle {
            anchors.fill: parent
            visible: Theme.singleBar
            color: Theme.backgroundFor("bar", Theme.surface)
        }

        Item {
            id: rightAnchor
            anchors {
                right: parent.right
                rightMargin: Theme.marginFor("bar")
                verticalCenter: parent.verticalCenter
            }
            width: 1
            height: Theme.barHeight - 8
            opacity: 0
        }

        Item {
            id: barContent
            anchors {
                fill: parent
                leftMargin: Theme.marginFor("bar")
                rightMargin: Theme.marginFor("bar")
            }

            BarIsland { moduleDelegate: barModuleDelegate; id: leftZone; zone: "left"; anchors.left: parent.left }
            BarIsland { moduleDelegate: barModuleDelegate; id: rightZone; zone: "right"; anchors.right: parent.right }
            BarIsland {
                moduleDelegate: barModuleDelegate
                zone: "center"
                x: Math.max(leftZone.width + 6, Math.min((parent.width - width) / 2,
                    rightZone.x - width - 6))
            }
        }
    }

    IpcHandler {
        target: "dashboard"
        enabled: bar.isPrimaryScreen

        function toggle(): void { bar.toggleDashboard() }
        function open(): void {
            NotifService.panelOpen = false;
            ControlService.close();
            bar.dashboardOpen = true;
        }
        function close(): void { bar.dashboardOpen = false }
    }

    Component {
        id: barModuleDelegate

        Loader {
            required property string modelData
            sourceComponent: bar.moduleComponent(modelData)
            width: item && item.visible ? item.implicitWidth : 0
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    function showPower(): void {
        dashboardOpen = false;
        NotifService.panelOpen = false;
        ControlService.close();
        settingsPanel.close();
        powerMenu.open = true;
    }

    Panels.PowerMenu {
        id: powerMenu
        screen: bar.screen
    }

    IpcHandler {
        target: "power"
        enabled: bar.isPrimaryScreen
        function open(): void { bar.showPower() }
        function close(): void { powerMenu.open = false }
        function toggle(): void {
            if (powerMenu.open) powerMenu.open = false;
            else bar.showPower();
        }
    }

    DashboardPopup {
        id: dashboardPopup
        targetScreen: bar.screen
        open: bar.dashboardOpen
        onClosedByPopup: {
            dashboardCooldown.restart();
            bar.dashboardOpen = false;
        }
        onOpenControlRequested: tab => {
            bar.dashboardOpen = false;
            ControlService.openTab(tab, bar.screenName);
        }
        onOpenPowerRequested: bar.showPower()
        onLockRequested: {
            bar.dashboardOpen = false;
            powerMenu.runAction(0);
        }
        onOpenSettingsRequested: {
            bar.dashboardOpen = false;
            settingsPanel.show();
        }
    }

    SettingsPanel {
        id: settingsPanel
        targetScreen: bar.screen
    }

    NotificationCenterPopup {
        id: notificationCenterPopup
        screen: bar.screen
        anchorItem: rightAnchor
        open: bar.showNotifCenter
        onClosedByPopup: {
            notifCooldown.restart();
            NotifService.panelOpen = false;
        }
    }

    ControlCenterPopup {
        id: controlCenterPopup
        screen: bar.screen
        anchorItem: rightZone
        open: bar.showControlCenter
        onClosedByPopup: {
            controlCooldown.restart();
            ControlService.close();
        }
    }
}
