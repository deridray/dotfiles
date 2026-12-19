import QtQuick
import QtQuick.Layouts
import "../services"

DashCommand {
    id: action
    required property string label
    readonly property bool iconsOnly: Theme.overrideFor("dashboard").quickActionIconsOnly === true
    text: iconsOnly ? "" : label
    horizontalAlignment: Text.AlignHCenter
    Layout.fillWidth: iconsOnly
    Layout.preferredWidth: iconsOnly ? 36 : implicitWidth
    Layout.minimumWidth: iconsOnly ? 32 : implicitWidth
    Layout.minimumHeight: iconsOnly ? 36 : 26
    Accessible.role: Accessible.Button
    Accessible.name: label || "Screen recorder"
    Accessible.onPressAction: action.triggered()
}
