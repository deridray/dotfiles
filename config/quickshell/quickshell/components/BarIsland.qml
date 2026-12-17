import QtQuick
import "../services"

Rectangle {
    id: island
    required property string zone
    required property Component moduleDelegate
    implicitWidth: modules.implicitWidth + 8
    implicitHeight: Theme.barHeight - 2
    anchors.verticalCenter: parent.verticalCenter
    radius: Theme.radiusFor("bar") * 1.3
    color: !Theme.singleBar && modules.width > 0 ? Theme.backgroundFor("bar", Theme.surface) : "transparent"
    border.width: !Theme.singleBar && modules.width > 0 ? 1 : 0
    border.color: Theme.backgroundFor("bar", Theme.outlineVariant)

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

