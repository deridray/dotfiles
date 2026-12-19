import QtQuick
import "../services"

// One reversible timeline drives the surface and its content. Reversals start
// at the current frame so rapid keyboard toggles don't flash the full panel.
QtObject {
    id: motion
    required property Item panel
    readonly property bool entering: animation.running && animation.to === 1
    signal finishedClosing()

    function run(opening, instant = false) {
        animation.stop();
        if (instant) {
            panel.reveal = opening ? 1 : 0;
            return;
        }
        const island = panel.island;
        const ms = island ? (opening ? 360 : 245)
            : panel.section === "flyout" ? 145
            : panel.compactMotion ? (opening ? 85 : 70) : (opening ? 190 : 130);
        animation.to = opening ? 1 : 0;
        animation.duration = Theme.animationMs(ms * Math.sqrt(Math.abs(animation.to - panel.reveal)), panel.section);
        animation.easing.type = island ? Easing.BezierSpline : opening ? Easing.OutCubic : Easing.InCubic;
        if (island) animation.easing.bezierCurve = opening
            ? [0.19, 0.88, 0.24, 1, 1, 1] : [0.36, 0, 0.22, 1, 1, 1];
        animation.start();
    }
    readonly property NumberAnimation animation: NumberAnimation {
        target: motion.panel
        property: "reveal"
        onFinished: if (to === 0) motion.finishedClosing()
    }
}
