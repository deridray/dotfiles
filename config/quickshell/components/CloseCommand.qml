import QtQuick
import QtQuick.Layouts
import "../services"

DashCommand {
    id: button
    property string backText: ""
    readonly property bool iconOnly: Theme.closeIcon && !backText
    text: backText || (iconOnly ? "" : "close")
    font.family: iconOnly ? Theme.barIconFamily : Theme.overrideFor(section).font || Theme.monoFamily
    horizontalAlignment: Text.AlignHCenter
    Layout.minimumWidth: Math.max(30, implicitWidth)
    Accessible.role: Accessible.Button
    Accessible.name: backText ? "Back" : "Close"
    Accessible.onPressAction: button.triggered()
}
