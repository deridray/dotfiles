import QtQuick
import "../services"

Rectangle {
    required property bool checked
    signal toggled()
    implicitWidth: 40
    implicitHeight: 22
    radius: height / 2
    color: checked ? Theme.primary : Theme.surfaceContainerHighest
    Behavior on color { ColorAnimation { duration: 120 } }
    Rectangle {
        x: checked ? 21 : 3
        y: 3
        width: 16
        height: 16
        radius: 8
        color: checked ? Theme.textOnPrimary : Theme.outline
        Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: toggled()
    }
}
