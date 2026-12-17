import QtQuick
import "../services"

Rectangle {
    id: panel
    required property string section
    property real reveal: 1
    radius: Theme.radiusFor(section) * 1.4
    color: Theme.backgroundFor(section, Theme.surface)
    border.color: Theme.backgroundFor(section, Theme.outlineVariant)
    opacity: reveal
    scale: 0.965 + 0.035 * reveal
    transformOrigin: Theme.bottomBar ? Item.Bottom : Item.Top
    transform: Translate { y: (panel.reveal - 1) * (Theme.bottomBar ? -6 : 6) }
    clip: true

    function enter(): void { entrance.restart() }

    NumberAnimation on reveal {
        id: entrance
        running: false
        from: 0
        to: 1
        duration: Theme.animationMs(190, section)
        easing.type: Easing.OutCubic
    }
}
