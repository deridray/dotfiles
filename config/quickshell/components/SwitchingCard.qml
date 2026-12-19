import QtQuick
import "../services"

// Switch pages without remapping the window or restarting the island reveal.
PanelCard {
    id: card
    property bool alternate: false
    function selectPage(next: bool): void {
        if (alternate === next) return;
        if (reveal > 0) change.restart();
        alternate = next;
    }
    NumberAnimation {
        id: change
        target: card
        property: "pageProgress"
        from: 0
        to: 1
        duration: Theme.animationMs(175, card.section)
        easing.type: Easing.OutCubic
    }
    Behavior on height {
        enabled: change.running
        NumberAnimation { duration: Theme.animationMs(175, card.section); easing.type: Easing.OutCubic }
    }
    Behavior on width {
        enabled: change.running || (card.compactMotion && card.reveal === 1 && !card.entering)
        NumberAnimation { duration: Theme.animationMs(change.running ? 175 : 110, card.section); easing.type: Easing.OutCubic }
    }
}
