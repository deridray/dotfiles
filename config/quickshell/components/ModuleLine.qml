import QtQuick
import "../services"

Rectangle {
    id: line
    required property bool hovered
    property bool active: false

    anchors.bottom: parent.bottom
    anchors.bottomMargin: 1
    anchors.horizontalCenter: parent.horizontalCenter
    height: 2
    radius: height / 2
    color: Theme.primary
    width: active || hovered ? Math.max(0, parent.width - 10) : 0

    Behavior on width {
        NumberAnimation { duration: 170; easing.type: Easing.OutCubic }
    }

    // Replay the expansion when a hovered control becomes active.
    onActiveChanged: if (active && hovered) expand.restart()
    NumberAnimation on scale {
        id: expand
        running: false
        from: 0
        to: 1
        duration: 170
        easing.type: Easing.OutCubic
    }
}
