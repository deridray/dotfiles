import QtQuick
import Quickshell
import Quickshell.Networking
import "../services"

Item {
    id: root
    readonly property bool icons: Theme.iconsFor("network")
    readonly property int displayMode: Theme.overrideFor("network").displayMode ?? 0

    property bool controlOpen: false
    signal openNetworkControl()

    readonly property WifiDevice wifiDevice: {
        const devs = Networking.devices.values;
        if (!devs) return null;
        for (let i = 0; i < devs.length; i++) {
            if (devs[i].type === DeviceType.Wifi) return devs[i];
        }
        return null;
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

    readonly property bool wiredConnected: {
        for (let i = 0; i < wiredDevices.length; i++) {
            if (wiredDevices[i].connected) return true;
        }
        return false;
    }

    readonly property WifiNetwork connectedWifi: {
        const dev = wifiDevice;
        if (!dev || !dev.networks) return null;
        const nets = dev.networks.values;
        if (!nets) return null;
        for (let i = 0; i < nets.length; i++) {
            if (nets[i] && nets[i].connected) return nets[i];
        }
        return null;
    }

    readonly property bool hasWifi: wifiDevice !== null
    readonly property bool isConnected: connectedWifi !== null || wiredConnected
    readonly property real signalStrength: connectedWifi ? connectedWifi.signalStrength : -1
    readonly property bool wifiDisabled: hasWifi && !Networking.wifiEnabled && !wiredConnected

    readonly property string networkIcon: {
        if (connectedWifi) return "";
        if (wiredConnected) return "";
        return wifiDisabled ? "󰤭" : "󰤯";
    }

    visible: hasWifi || wiredDevices.length > 0
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    implicitWidth: row.implicitWidth + Theme.paddingFor("network") * 2
    implicitHeight: Theme.barHeight - 8

    ModuleLine {
        hovered: root.parent?.lineHovered ?? false
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.spacingFor("network")
        scale: mouseArea.pressed ? 0.92 : 1.0

        Behavior on scale {
            NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
        }

        Text {
            visible: root.icons && !Theme.formatHasIcon("network")
            anchors.verticalCenter: parent.verticalCenter
            text: root.networkIcon
            font.family: root.isConnected ? Theme.barIconFamily : Theme.monoFamily
            // Font Awesome Free has one Wi-Fi glyph. Keep signal feedback through brightness.
            opacity: !root.connectedWifi || root.signalStrength >= 0.75 ? 1
                : root.signalStrength >= 0.5 ? 0.86 : root.signalStrength >= 0.25 ? 0.72 : 0.58
            Behavior on opacity { NumberAnimation { duration: 150 } }
            font.pixelSize: Theme.px("network", Theme.iconSizeFor("network"))
            color: root.controlOpen
                ? Theme.accentFor("network")
                : (root.wifiDisabled
                    ? Theme.error
                    : (root.isConnected ? Theme.accentFor("network") : Theme.textOnSurfaceVariant))

            Behavior on color {
                ColorAnimation { duration: 150 }
            }
        }

        Text {
            visible: Theme.hasFormat("network") || !root.icons || root.displayMode !== 0
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
            readonly property string defaultText: {
                if (root.connectedWifi) {
                    if (root.displayMode === 2) return root.connectedWifi.name;
                    if (root.displayMode === 3) return Math.round(root.signalStrength * 100) + "%";
                    return "wi-fi";
                }
                return root.wiredConnected ? "wired" : root.wifiDisabled ? "off" : "offline";
            }
            text: Theme.formatText("network", {
                name: root.connectedWifi?.name || (root.wiredConnected ? "wired" : ""),
                signal: root.signalStrength >= 0 ? Math.round(root.signalStrength * 100) : 0,
                state: root.isConnected ? "connected" : root.wifiDisabled ? "disabled" : "offline",
                icon: root.networkIcon
            }, defaultText)
            width: Math.min(implicitWidth, Theme.maxWidthFor("network", 140))
            elide: Text.ElideRight
            font.family: Theme.formatHasIcon("network") ? Theme.monoFamily : Theme.fontFor("network")
            font.pixelSize: Theme.px("network", Theme.fontSize - 1)
            font.weight: Theme.fontWeightFor("network")
            color: root.controlOpen ? Theme.accentFor("network") : Theme.textOnSurface
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor

        onPressed: root.parent.clearHighlight()
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                if (root.hasWifi) Networking.wifiEnabled = !Networking.wifiEnabled;
            } else {
                root.openNetworkControl();
            }
        }
    }
}
