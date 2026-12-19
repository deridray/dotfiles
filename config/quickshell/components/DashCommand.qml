import QtQuick
import QtQuick.Layouts
import "../services"

IconLabel {
    id: command
    signal triggered()
    verticalAlignment: Text.AlignVCenter
    Layout.minimumHeight: 26
    color: !enabled ? Theme.outline : pointer.containsMouse ? Theme.textOnSurface : Theme.primary
    font.underline: pointer.containsMouse
    scale: pointer.pressed ? 0.96 : 1
    Behavior on scale { NumberAnimation { duration: 90 } }
    Behavior on color { ColorAnimation { duration: 110 } }
    MouseArea {
        id: pointer
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: command.triggered()
    }
}
