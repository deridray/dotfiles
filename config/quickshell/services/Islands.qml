pragma Singleton

import Quickshell

// Coordinates are local to each layer surface's output.
Singleton {
    property var bars: []
    property var panels: []
    // Toast placement depends on open panels, so keep registration independent.
    property var toasts: []

    function barFor(output) {
        return bars.find(bar => bar && bar.output === output) ?? null;
    }

    function coverage(bar, zone = "center") {
        let amount = 0;
        for (const panel of panels) {
            if (panel && panel.barItem === bar && panel.zone === zone && panel.replacesPill)
                amount = Math.max(amount, panel.reveal);
        }
        return Math.min(1, amount * 4);
    }
}
