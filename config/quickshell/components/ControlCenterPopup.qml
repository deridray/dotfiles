import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import "../services"
import "." as Panels

Panels.BarOverlay {
    id: popup

    layerName: "quickshell-control"
    panel: card
    property bool open: false
    signal closedByPopup()
    visible: open
    onDismissed: closedByPopup()

    onOpenChanged: {
        if (open) {
            brightnessReadProc.running = true;
            card.enter();
            card.forceActiveFocus();
        } else {
            expandedNetworkName = "";
        }
    }

    property string expandedNetworkName: ""
    property int brightnessPct: -1

    Process {
        id: brightnessReadProc
        command: ["brightnessctl", "-m", "info"]
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: line => {
                const parts = line.trim().split(",");
                if (parts.length >= 4) {
                    const val = parseInt(parts[3].replace("%", ""), 10);
                    if (!isNaN(val)) popup.brightnessPct = val;
                }
            }
        }
    }

    // Track all audio nodes so volumes/mutes remain reactive
    readonly property var audioNodes: {
        if (!popup.open || ControlService.activeTab !== "audio") return [];
        const list = Pipewire.nodes.values;
        if (!list) return [];
        const res = [];
        for (let i = 0; i < list.length; i++) {
            const n = list[i];
            if (n && n.audio !== null) res.push(n);
        }
        return res;
    }

    PwObjectTracker {
        objects: popup.audioNodes
    }

    readonly property var outputNodes: {
        const res = [];
        for (let i = 0; i < audioNodes.length; i++) {
            const n = audioNodes[i];
            if (n.type === PwNodeType.AudioSink) res.push(n);
        }
        return res;
    }

    readonly property var inputNodes: {
        const res = [];
        for (let i = 0; i < audioNodes.length; i++) {
            const n = audioNodes[i];
            if (n.type === PwNodeType.AudioSource) res.push(n);
        }
        return res;
    }

    readonly property var streamNodes: {
        const res = [];
        for (let i = 0; i < audioNodes.length; i++) {
            const n = audioNodes[i];
            if (n.type === PwNodeType.AudioOutStream) res.push(n);
        }
        return res;
    }

    readonly property var wiredDevices: {
        const devs = Networking.devices.values;
        const res = [];
        if (!devs) return res;
        for (let i = 0; i < devs.length; i++) {
            if (devs[i].type === DeviceType.Wired) res.push(devs[i]);
        }
        return res;
    }

    readonly property WifiDevice wifiDevice: {
        const devs = Networking.devices.values;
        if (!devs) return null;
        for (let i = 0; i < devs.length; i++) {
            if (devs[i].type === DeviceType.Wifi) return devs[i];
        }
        return null;
    }

    readonly property var sortedWifiNetworks: {
        if (!popup.open || ControlService.activeTab !== "network") return [];
        if (!wifiDevice || !wifiDevice.networks) return [];
        const nets = wifiDevice.networks.values;
        if (!nets) return [];
        const copy = [];
        for (let i = 0; i < nets.length; i++) {
            if (nets[i] && nets[i].name !== "") copy.push(nets[i]);
        }
        copy.sort((a, b) => {
            if (a.connected !== b.connected) return a.connected ? -1 : 1;
            if (a.known !== b.known) return a.known ? -1 : 1;
            return b.signalStrength - a.signalStrength;
        });
        return copy;
    }

    readonly property BluetoothAdapter btAdapter: Bluetooth.defaultAdapter

    readonly property var sortedBtDevices: {
        if (!popup.open || ControlService.activeTab !== "bluetooth") return [];
        const devs = btAdapter && btAdapter.devices ? btAdapter.devices.values : Bluetooth.devices.values;
        if (!devs) return [];
        const copy = [];
        for (let i = 0; i < devs.length; i++) {
            const d = devs[i];
            if (d && (d.paired || d.connected || (d.deviceName && d.deviceName !== ""))) {
                copy.push(d);
            }
        }
        copy.sort((a, b) => {
            if (a.connected !== b.connected) return a.connected ? -1 : 1;
            if (a.paired !== b.paired) return a.paired ? -1 : 1;
            return (a.deviceName || a.name || "").localeCompare(b.deviceName || b.name || "");
        });
        return copy;
    }

    function formatDuration(seconds: double): string {
        if (!seconds || seconds <= 0 || isNaN(seconds)) return "--";
        const mins = Math.round(seconds / 60);
        const h = Math.floor(mins / 60);
        const m = mins % 60;
        return h > 0 ? (h + "h " + m + "m") : (m + "m");
    }

    readonly property var tabs: ["network", "bluetooth", "audio", "power"]

    Timer {
        id: brightnessTimer
        interval: 60
        onTriggered: Quickshell.execDetached(["brightnessctl", "set", popup.brightnessPct + "%"])
    }

    PanelCard {
        id: card
        section: "controlCenter"
        readonly property int inset: Math.max(12, Theme.paddingFor(section) * 2)
        x: popup.panelX
        y: popup.panelY
        width: Math.min(parent.width - 12, Math.max(500, Math.min(660, Theme.fontSizeFor(section) * 36)))
        implicitHeight: Math.min(560, popup.availableHeight, contentCol.implicitHeight + inset * 2)
        focus: popup.open
        Keys.onEscapePressed: popup.closedByPopup()

        ColumnLayout {
            id: contentCol
            anchors.fill: parent
            anchors.margins: card.inset
            spacing: 8
            Panels.ConsoleHeader {
                section: "controlCenter"
                title: "control"
                onDismissed: popup.closedByPopup()
            }
            ChoiceStrip {
                Layout.fillWidth: true
                section: "controlCenter"
                choices: ["󰤨  network", "󰂯  bluetooth", "󰕾  audio", "󰁹  power"]
                selected: popup.tabs.indexOf(ControlService.activeTab)
                onPicked: i => ControlService.activeTab = popup.tabs[i]
            }
            Flickable {
                id: tabFlick
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 0
                implicitHeight: contentHeight
                contentWidth: width
                contentHeight: page.implicitHeight
                clip: true
                interactive: contentHeight > height
                boundsBehavior: Flickable.StopAtBounds
                Loader {
                    id: page
                    width: tabFlick.width
                    active: popup.open
                    sourceComponent: [networkPage, bluetoothPage, audioPage, powerPage][popup.tabs.indexOf(ControlService.activeTab)] || networkPage
                    onLoaded: tabFlick.contentY = 0
                }
            }
        }
    }

    Component {
        id: networkPage
        ColumnLayout {
            spacing: 10
            Repeater {
                model: popup.wiredDevices
                delegate: RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    DashMono {
                        section: "controlCenter"
                        Layout.fillWidth: true
                        text: "󰈀  " + modelData.name
                    }
                    DashMono {
                        section: "controlCenter"
                        text: modelData.connected ? "connected" + (modelData.linkSpeed > 0 ? "  " + modelData.linkSpeed + " Mbps" : "")
                            : modelData.hasLink ? "link detected" : "disconnected"
                        color: modelData.connected ? Theme.primary : Theme.textOnSurfaceVariant
                    }
                }
            }
            DashRule { visible: popup.wiredDevices.length > 0 }
            Panels.RadioHeader {
                available: !!popup.wifiDevice
                label: available ? "wi-fi" : "no wi-fi adapter"
                powered: Networking.wifiEnabled
                scanning: !!popup.wifiDevice?.scannerEnabled
                onScan: popup.wifiDevice.scannerEnabled = !scanning
                onToggle: Networking.wifiEnabled = !Networking.wifiEnabled
            }
            DashMono {
                section: "controlCenter"
                visible: !!popup.wifiDevice && Networking.wifiEnabled && !popup.sortedWifiNetworks.length
                text: "no networks found"
                color: Theme.textOnSurfaceVariant
            }
            Repeater {
                model: Networking.wifiEnabled ? popup.sortedWifiNetworks : []
                delegate: ColumnLayout {
                    id: wifi
                    required property var modelData
                    readonly property bool secured: modelData.security !== WifiSecurityType.Open && modelData.security !== WifiSecurityType.Owe
                    readonly property bool expanded: popup.expandedNetworkName === modelData.name && !modelData.connected
                    Layout.fillWidth: true
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12
                        DashMono {
                            section: "controlCenter"
                            text: modelData.signalStrength >= 0.75 ? "󰤨" : modelData.signalStrength >= 0.5 ? "󰤥" : modelData.signalStrength >= 0.25 ? "󰤢" : "󰤟"
                            color: modelData.connected ? Theme.primary : Theme.textOnSurfaceVariant
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            DashMono {
                                section: "controlCenter"
                                Layout.fillWidth: true
                                text: modelData.name
                                color: modelData.connected ? Theme.primary : Theme.textOnSurface
                            }
                            DashMono {
                                section: "controlCenter"
                                Layout.fillWidth: true
                                font.pixelSize: Theme.px("controlCenter", 11)
                                text: (wifi.secured ? "󰌾  " : "") + (modelData.stateChanging
                                    ? ConnectionState.toString(modelData.state) + "..."
                                    : modelData.connected ? "connected" : modelData.known ? "saved" : WifiSecurityType.toString(modelData.security))
                                color: Theme.textOnSurfaceVariant
                            }
                        }
                        DashCommand {
                            section: "controlCenter"
                            visible: modelData.known && !modelData.connected
                            text: "forget"
                            onTriggered: modelData.forget()
                        }
                        DashCommand {
                            section: "controlCenter"
                            text: modelData.connected ? "disconnect" : wifi.expanded ? "cancel" : "connect"
                            onTriggered: {
                                if (modelData.connected) modelData.disconnect();
                                else if (modelData.known || !wifi.secured) modelData.connect();
                                else popup.expandedNetworkName = wifi.expanded ? "" : modelData.name;
                            }
                        }
                    }
                    RowLayout {
                        visible: wifi.expanded
                        Layout.fillWidth: true
                        onVisibleChanged: {
                            if (visible) password.forceActiveFocus();
                            else password.clear();
                        }
                        DashMono { section: "controlCenter"; text: "password"; color: Theme.textOnSurfaceVariant }
                        TextInput {
                            id: password
                            Layout.fillWidth: true
                            echoMode: TextInput.Password
                            font.family: Theme.monoFamily
                            font.pixelSize: Theme.fontSizeFor("controlCenter")
                            color: Theme.textOnSurface
                            clip: true
                            function join(): void {
                                if (!text.length) return;
                                const key = text;
                                popup.expandedNetworkName = "";
                                wifi.modelData.connectWithPsk(key);
                            }
                            onAccepted: join()
                        }
                        DashCommand { section: "controlCenter"; text: "join"; onTriggered: password.join() }
                    }
                }
            }
        }
    }

    Component {
        id: bluetoothPage
        ColumnLayout {
            spacing: 10
            Panels.RadioHeader {
                id: adapter
                available: !!popup.btAdapter
                label: available ? "bluetooth  " + popup.btAdapter.name : "no bluetooth adapter"
                powered: !!popup.btAdapter?.enabled
                scanning: !!popup.btAdapter?.discovering
                onScan: popup.btAdapter.discovering = !scanning
                onToggle: popup.btAdapter.enabled = !powered
            }
            DashRule { visible: adapter.powered }
            DashMono {
                section: "controlCenter"
                visible: adapter.powered && !popup.sortedBtDevices.length
                text: "no devices found"
                color: Theme.textOnSurfaceVariant
            }
            Repeater {
                model: adapter.powered ? popup.sortedBtDevices : []
                delegate: RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 12
                    DashMono {
                        section: "controlCenter"
                        text: modelData.connected ? "󰂱" : modelData.paired ? "󰂯" : "󰂰"
                        color: modelData.connected ? Theme.primary : Theme.textOnSurfaceVariant
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        DashMono {
                            section: "controlCenter"
                            Layout.fillWidth: true
                            text: modelData.deviceName || modelData.name || modelData.address
                            color: modelData.connected ? Theme.primary : Theme.textOnSurface
                        }
                        DashMono {
                            section: "controlCenter"
                            Layout.fillWidth: true
                            font.pixelSize: Theme.px("controlCenter", 11)
                            color: Theme.textOnSurfaceVariant
                            text: {
                                const state = modelData.pairing ? "pairing..." : BluetoothDeviceState.toString(modelData.state);
                                if (!modelData.batteryAvailable || isNaN(modelData.battery)) return state;
                                return state + "  " + Math.round(modelData.battery * (modelData.battery <= 1 ? 100 : 1)) + "%";
                            }
                        }
                    }
                    DashCommand {
                        section: "controlCenter"
                        visible: modelData.paired
                        text: "forget"
                        onTriggered: modelData.forget()
                    }
                    DashCommand {
                        section: "controlCenter"
                        text: !modelData.paired ? (modelData.pairing ? "cancel" : "pair")
                            : modelData.connected ? "disconnect" : "connect"
                        onTriggered: {
                            if (!modelData.paired) {
                                if (modelData.pairing) modelData.cancelPair();
                                else modelData.pair();
                            } else if (modelData.connected) modelData.disconnect();
                            else modelData.connect();
                        }
                    }
                }
            }
        }
    }

    Component {
        id: audioPage
        ColumnLayout {
            spacing: 8
            DashMono {
                section: "controlCenter"
                visible: !popup.outputNodes.length && !popup.inputNodes.length && !popup.streamNodes.length
                text: "no audio devices"
                color: Theme.textOnSurfaceVariant
            }
            Repeater {
                model: ["󰕾  output", "󰍬  input", "󰎆  applications"]
                delegate: ColumnLayout {
                    id: group
                    required property int index
                    required property string modelData
                    readonly property var channels: index === 0 ? popup.outputNodes : index === 1 ? popup.inputNodes : popup.streamNodes
                    Layout.fillWidth: true
                    visible: channels.length > 0
                    spacing: 6
                    DashRule { visible: group.index > 0 }
                    DashMono { section: "controlCenter"; text: group.modelData; color: Theme.textOnSurfaceVariant }
                    Repeater {
                        model: group.channels
                        delegate: Panels.AudioChannel {}
                    }
                }
            }
        }
    }

    Component {
        id: powerPage
        ColumnLayout {
            id: power
            readonly property UPowerDevice bat: UPower.displayDevice
            readonly property bool hasBat: !!bat && bat.ready && bat.isPresent
            readonly property var profiles: [PowerProfile.PowerSaver, PowerProfile.Balanced, PowerProfile.Performance]
            spacing: 10
            RowLayout {
                visible: popup.brightnessPct >= 0
                Layout.fillWidth: true
                spacing: 16
                DashMono { section: "controlCenter"; text: "󰃠  brightness" }
                SettingSlider {
                    Layout.fillWidth: true
                    from: 5
                    to: 100
                    value: popup.brightnessPct
                    onEdited: v => {
                        popup.brightnessPct = v;
                        if (!brightnessTimer.running) brightnessTimer.start();
                    }
                }
                DashMono {
                    section: "controlCenter"
                    Layout.preferredWidth: font.pixelSize * 3
                    horizontalAlignment: Text.AlignRight
                    text: popup.brightnessPct + "%"
                }
            }
            DashMono { section: "controlCenter"; text: "power profile"; color: Theme.textOnSurfaceVariant }
            ChoiceStrip {
                section: "controlCenter"
                Layout.fillWidth: true
                choices: PowerProfiles.hasPerformanceProfile ? ["󰌪  saver", "󰾅  balanced", "󰓅  performance"] : ["󰌪  saver", "󰾅  balanced"]
                selected: power.profiles.indexOf(PowerProfiles.profile)
                onPicked: i => PowerProfiles.profile = power.profiles[i]
            }
            DashRule { visible: power.hasBat }
            ColumnLayout {
                visible: power.hasBat
                Layout.fillWidth: true
                spacing: 8
                readonly property real charge: !power.hasBat || isNaN(power.bat.percentage) ? 0
                    : power.bat.percentage * (power.bat.percentage <= 1 ? 100 : 1)
                id: battery
                RowLayout {
                    Layout.fillWidth: true
                    DashMono { section: "controlCenter"; Layout.fillWidth: true; text: "󰁹  " + (power.bat?.model || "battery") }
                    DashMono { section: "controlCenter"; text: Math.round(battery.charge) + "%"; color: Theme.primary }
                }
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 6
                    radius: 3
                    color: Theme.surfaceContainerHighest
                    Rectangle {
                        width: parent.width * Math.max(0, Math.min(1, battery.charge / 100))
                        height: parent.height
                        radius: 3
                        color: battery.charge < 15 ? Theme.error : Theme.primary
                    }
                }
                Repeater {
                    model: ["state", "time", "energy", "rate", "health"]
                    delegate: RowLayout {
                        required property string modelData
                        Layout.fillWidth: true
                        visible: modelData !== "health" || !!power.bat?.healthSupported
                        DashMono { section: "controlCenter"; text: modelData; Layout.fillWidth: true; color: Theme.textOnSurfaceVariant }
                        DashMono {
                            section: "controlCenter"
                            text: {
                                const b = power.bat;
                                if (!power.hasBat) return "--";
                                switch (modelData) {
                                case "state": return UPowerDeviceState.toString(b.state);
                                case "time":
                                    if (b.state === UPowerDeviceState.Charging && b.timeToFull > 0)
                                        return popup.formatDuration(b.timeToFull) + " to full";
                                    return b.timeToEmpty > 0 ? popup.formatDuration(b.timeToEmpty) + " left" : "--";
                                case "energy": return isNaN(b.energy) ? "--" : b.energy.toFixed(1) + " / " + b.energyCapacity.toFixed(1) + " Wh";
                                case "rate": return isNaN(b.changeRate) ? "--" : b.changeRate.toFixed(1) + " W";
                                default: return b.healthSupported ? Math.round(b.healthPercentage) + "%" : "--";
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
