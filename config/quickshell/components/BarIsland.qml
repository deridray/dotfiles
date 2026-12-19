import QtQuick
import "../services"

Rectangle {
    id: island
    required property string zone
    required property Component moduleDelegate
    property bool attached: false
    readonly property bool handle: zone === "center" && !modules.implicitWidth && Theme.centerOnly
    implicitWidth: handle ? 64 : modules.implicitWidth + 8
    implicitHeight: Theme.barHeight - 2
    anchors.verticalCenter: parent.verticalCenter
    radius: Theme.radiusFor("bar") * 1.3
    color: !attached && !Theme.singleBar && !Theme.centerOnly && modules.width > 0 ? Theme.backgroundFor("bar", Theme.surface) : "transparent"
    border.width: !attached && !Theme.singleBar && !Theme.centerOnly && modules.width > 0 ? 1 : 0
    border.color: Theme.backgroundFor("bar", Theme.outlineVariant)

    Rectangle {
        visible: island.handle
        anchors.centerIn: parent
        width: 26
        height: 3
        radius: 2
        color: Theme.primary
    }

    Row {
        id: modules
        anchors.centerIn: parent
        spacing: Theme.spacingFor("bar")
        Repeater {
            model: Theme.barModulesForZone(island.zone)
            delegate: island.moduleDelegate
        }
    }
}

