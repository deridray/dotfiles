import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"
import "." as Panels
import "../settings" as Settings

PanelWindow {
    id: bar

    IdleInhibitor {
        window: bar
        enabled: PowerService.caffeine
    }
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
        if (id === "visualizer") return visualizerComponent;
        if (id === "recorder") return recorderComponent;
        if (id === "clock") return clockComponent;
        if (id === "tray") return trayComponent;
        if (id === "language") return languageComponent;
        if (id === "bluetooth") return bluetoothComponent;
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
    Component {
        id: visualizerComponent
        Panels.AudioVisualizer {
            compact: true
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: bar.toggleDashboard()
            }
        }
    }
    Component { id: languageComponent; LanguageModule {} }
    Component { id: trayComponent; TrayModule { targetScreen: bar.screen } }
    Component {
        id: notificationsComponent
        NotificationsModule {
            panelOpen: bar.showNotifCenter
            onToggleRequested: bar.toggleNotifCenter()
        }
    }
    Component {
        id: bluetoothComponent
        BluetoothModule {
            controlOpen: bar.showControlCenter && ControlService.activeTab === "bluetooth"
            onOpenBluetoothControl: bar.openControlTab("bluetooth")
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
            accent: Theme.accentFor("cpu")
            percentValue: SystemStats.cpuUsage
        }
    }
    Component {
        id: ramComponent
        StatModule {
            metric: "ram"
            glyph: "󰍛"
            accent: Theme.accentFor("ram")
            percentValue: SystemStats.ramPercent
        }
    }
    Component {
        id: gpuComponent
        StatModule {
            metric: "gpu"
            glyph: "󰢮"
            accent: Theme.accentFor("gpu")
            percentValue: SystemStats.gpuAvailable ? SystemStats.gpuUsage : -1
        }
    }

    anchors {
        top: !Theme.bottomBar
        bottom: Theme.bottomBar
        left: true
        right: true
    }

    // Keep the layer buffer stable across opens, tab switches and closes.
    // Only the strip reserves desktop space and accepts pointer input.
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: Theme.barHeight
    mask: Region { item: barRoot }
    implicitHeight: Theme.dynamicIsland ? Math.max(Theme.barHeight, screen?.height ?? 0) : Theme.barHeight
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
            NotifService.panelOpen = true;
            ControlService.close();
        }
    }

    function openControlTab(tab: string): void {
        if (ControlService.open && ControlService.activeTab === tab) {
            ControlService.close();
        } else if (!controlCooldown.running) {
            dashboardOpen = false;
            ControlService.openTab(tab, screenName);
        }
    }

    Item {
        id: barRoot
        width: parent.width
        height: Theme.barHeight
        y: Theme.bottomBar ? parent.height - height : 0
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

        BarCluster {
            id: barContent
            output: bar.screen
            moduleDelegate: barModuleDelegate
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

    property Item highlightedSlot: null
    readonly property var controlTabs: ControlService.moduleTabs

    function previewModule(name, source) {
        if ((dashboardOpen && !dashboardPopup.preview)
            || (controlCenterPopup.open && !controlCenterPopup.preview)) return;
        if (name === "clock") {
            if (dashboardCooldown.running || dashboardOpen) return;
            dashboardPopup.hoverSource = source;
            toggleDashboard();
        } else if (name === "notifications") {
            if (notifCooldown.running || showNotifCenter) return;
            controlCenterPopup.hoverSource = source;
            toggleNotifCenter();
        } else {
            if (controlCooldown.running) return;
            controlCenterPopup.hoverSource = source;
            dashboardOpen = false;
            ControlService.openTab(controlTabs[name], screenName);
        }
    }

    Component {
        id: barModuleDelegate

        Loader {
            id: slot
            required property string modelData
            readonly property bool lineHovered: bar.highlightedSlot === slot && trigger.hovered
            readonly property bool previewEnabled: modelData === "clock" ? Theme.layout.hoverDashboard === 1
                : modelData === "notifications" ? bar.isPrimaryScreen && Theme.layout.hoverNotifications === 1
                : !!bar.controlTabs[modelData] && Theme.layout.hoverControl === 1
            Item {
                anchors.centerIn: parent
                width: slot.width
                height: slot.previewEnabled ? Theme.barHeight : slot.height
                z: 1
                HoverHandler {
                    id: trigger
                    blocking: false
                    enabled: slot.width > 0 && slot.enabled && (slot.modelData === "clock"
                        || slot.modelData === "notifications" || !!bar.controlTabs[slot.modelData])
                    onHoveredChanged: {
                        if (hovered && enabled) {
                            bar.highlightedSlot = slot;
                            if (slot.previewEnabled) bar.previewModule(slot.modelData, trigger);
                        } else if (bar.highlightedSlot === slot) bar.highlightedSlot = null;
                    }
                }
            }
            // Clear on the module's own press before a popup can take pointer focus.
            function clearHighlight(): void {
                if (bar.highlightedSlot === slot) bar.highlightedSlot = null;
            }
            sourceComponent: bar.moduleComponent(modelData)
            width: item && item.visible ? item.implicitWidth : 0
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    Component {
        id: recorderComponent
        RecorderModule { onRequested: bar.showRecorder() }
    }

    function showRecorder(): void {
        dashboardOpen = false;
        NotifService.panelOpen = false;
        ControlService.close();
        powerMenu.open = false;
        settingsPanel.close();
        recorderMenu.open = true;
    }

    Panels.RecorderMenu {
        id: recorderMenu
        screen: bar.screen
        onSettingsRequested: settingsPanel.showPage("recorder")
    }

    IpcHandler {
        target: "recorder"
        enabled: bar.isPrimaryScreen
        function toggle(): void {
            if (recorderMenu.open) recorderMenu.open = false;
            else bar.showRecorder();
        }
        function open(): void { bar.showRecorder(); }
        function close(): void { recorderMenu.open = false; }
        function record(): void { recorderMenu.open = false; Recorder.toggleRecording(); }
        function pause(): void { Recorder.pause(); }
        function replay(): void { recorderMenu.open = false; Recorder.toggleReplay(); }
        function saveReplay(): void { Recorder.saveReplay(); }
        function stop(): void { Recorder.stop(); }
        function status(): string { return Recorder.state; }
        function performance(): void { Recorder.performance = !Recorder.performance; }
        function overlay(): void { Recorder.toggleOverlay(false); }
        function fps(): void { Recorder.toggleOverlay(true); }
        function microphone(): void { Recorder.toggleMic(); }
        function camera(): void { Recorder.toggleCamera(); }
        function stream(): void {
            if (Recorder.busy && Recorder.streaming) Recorder.stop();
            else if (!Recorder.busy) { recorderMenu.open = false; Recorder.begin("stream"); }
        }
        function saveClip(seconds: int): void { Recorder.saveClip(seconds); }
    }

    function showPower(): void {
        recorderMenu.open = false;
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
        onPreviewEnded: bar.dashboardOpen = false
        onClosedByPopup: {
            dashboardCooldown.restart();
            bar.dashboardOpen = false;
        }
        onOpenControlRequested: tab => {
            bar.dashboardOpen = false;
            ControlService.openTab(tab, bar.screenName);
        }
        onOpenRecorderRequested: bar.showRecorder()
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

    Settings.SettingsPanel {
        id: settingsPanel
        targetScreen: bar.screen
    }

    ControlCenterPopup {
        id: controlCenterPopup
        screen: bar.screen
        anchorItem: notifications ? rightAnchor : barContent.rightZone
        requestedView: bar.showNotifCenter ? "notifications" : bar.showControlCenter ? "controls" : ""
        function dismissView() {
            if (notifications) NotifService.panelOpen = false;
            else ControlService.close();
        }
        onPreviewEnded: dismissView()
        onClosedByPopup: {
            if (notifications) notifCooldown.restart();
            else controlCooldown.restart();
            dismissView();
        }
    }
}
