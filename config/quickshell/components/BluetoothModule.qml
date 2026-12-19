import QtQuick
import Quickshell.Bluetooth
import "../services"

Item {
    id: root
    property bool controlOpen: false
    signal openBluetoothControl()

    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter
    readonly property bool powered: !!adapter?.enabled
    readonly property var connected: powered ? (adapter.devices?.values ?? []).filter(d => d?.connected) : []
    readonly property string status: !adapter ? "unavailable" : !powered ? "off" : connected.length ? "connected" : "on"
    readonly property string deviceName: connected[0]?.deviceName || connected[0]?.name || ""
    readonly property int mode: Theme.overrideFor("bluetooth").displayMode ?? 0
    readonly property bool icons: Theme.iconsFor("bluetooth")
    readonly property string label: mode === 1 ? status : mode === 2 ? deviceName || status
        : mode === 3 ? String(connected.length) : connected.length ? String(connected.length) : icons ? "" : status

    implicitWidth: row.implicitWidth + Theme.paddingFor("bluetooth") * 2
    implicitHeight: Theme.barHeight - 8
    ModuleLine { hovered: root.parent?.lineHovered ?? false; active: root.controlOpen }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.spacingFor("bluetooth")
        Text {
            visible: root.icons && !Theme.formatHasIcon("bluetooth")
            anchors.verticalCenter: parent.verticalCenter
            text: ""
            font.family: "Font Awesome 7 Brands"
            font.pixelSize: Theme.px("bluetooth", Theme.iconSizeFor("bluetooth"))
            color: root.controlOpen || root.connected.length ? Theme.accentFor("bluetooth")
                : root.powered ? Theme.textOnSurfaceVariant : Theme.outline
            Behavior on color { ColorAnimation { duration: Theme.animationMs(140, "bluetooth") } }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: !!text
            text: Theme.formatText("bluetooth", {
                name: root.deviceName, count: root.connected.length, state: root.status, icon: ""
            }, root.label)
            textFormat: Text.PlainText
            width: Math.min(implicitWidth, Theme.maxWidthFor("bluetooth", 140))
            elide: Text.ElideRight
            font.family: Theme.formatHasIcon("bluetooth") ? Theme.monoFamily : Theme.fontFor("bluetooth")
            font.pixelSize: Theme.px("bluetooth", Theme.fontSize - 1)
            font.weight: Theme.fontWeightFor("bluetooth")
            color: Theme.textOnSurface
        }
    }
    MouseArea {
        id: pointer
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onPressed: root.parent.clearHighlight()
        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton) root.openBluetoothControl();
            else if (root.adapter) root.adapter.enabled = !root.powered;
        }
    }
}
