import QtQuick
import "../services"

// Shared slider for shell settings and device levels.
Item {
    id: root

    property real value: 0
    property real from: 0
    property real to: 1
    property real stepSize: 1
    property color accent: Theme.primary

    signal edited(real newValue)

    implicitWidth: 160
    implicitHeight: 22

    readonly property real ratio: {
        const span = root.to - root.from;
        if (span <= 0) return 0;
        return Math.max(0, Math.min(1, (root.value - root.from) / span));
    }

    function emitAt(x: real): void {
        if (!root.enabled) return;
        const t = Math.max(0, Math.min(1, x / Math.max(1, root.width)));
        let v = root.from + t * (root.to - root.from);
        if (root.stepSize > 0) v = Math.round(v / root.stepSize) * root.stepSize;
        v = Math.max(root.from, Math.min(root.to, Math.round(v * 1000) / 1000));
        root.edited(v);
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 6
        radius: height / 2
        color: Theme.surfaceContainerHighest
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width * root.ratio
        height: 6
        radius: height / 2
        color: root.enabled ? root.accent : Theme.outline

        Behavior on width {
            enabled: !drag.pressed
            NumberAnimation { duration: 70; easing.type: Easing.OutQuad }
        }
        Behavior on color { ColorAnimation { duration: 120 } }
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: (parent.width - width) * root.ratio
        width: 12
        height: 12
        radius: height / 2
        color: root.enabled ? root.accent : Theme.outline

        Behavior on x {
            enabled: !drag.pressed
            NumberAnimation { duration: 70; easing.type: Easing.OutQuad }
        }
        Behavior on color { ColorAnimation { duration: 120 } }
    }

    MouseArea {
        id: drag
        anchors.fill: parent
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
        onPressed: mouse => root.emitAt(mouse.x)
        onPositionChanged: mouse => {
            if (pressed) root.emitAt(mouse.x);
        }
    }
}
