import QtQuick
import QtQuick.Layouts
import "../services"

DashCommand {
    Layout.minimumWidth: 32
    Layout.minimumHeight: 32
    horizontalAlignment: Text.AlignHCenter
    font.family: Theme.barIconFamily
    font.pixelSize: Theme.px("dashboard", 14)
    font.underline: false
    Accessible.role: Accessible.Button
    Accessible.onPressAction: if (enabled) triggered()
}
