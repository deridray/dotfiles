import QtQuick
import "../services"

Item {
    id: visualizer
    property bool compact: false
    property bool requested: true
    readonly property bool showing: requested && Spectrum.shown
    property real reveal: showing ? 1 : 0
    visible: reveal > 0
    opacity: reveal
    clip: reveal < 1
    Behavior on reveal {
        NumberAnimation {
            duration: Theme.animationMs(visualizer.showing ? 210 : 155, "visualizer")
            easing.type: Easing.OutCubic
        }
    }
    readonly property int stride: compact ? 3 : 1
    readonly property int count: Spectrum.bands / stride
    readonly property color accent: compact ? Theme.accentFor("visualizer") : Theme.primary
    implicitWidth: compact ? Theme.maxWidthFor("visualizer", 72) * reveal : 240
    implicitHeight: compact ? Math.max(10, Theme.barHeight - 14) : 32 * reveal

    Loader {
        anchors.fill: parent
        active: visualizer.requested
        sourceComponent: Item {
            Component.onCompleted: Spectrum.listeners++
            Component.onDestruction: Spectrum.listeners--
            Repeater {
                model: visualizer.count
                delegate: Rectangle {
                    required property int index
                    readonly property real pitch: parent.width / visualizer.count
                    readonly property real level: {
                        const frame = Spectrum.levels;
                        if (!frame.length) return 0;
                        const i = index * visualizer.stride;
                        return visualizer.compact ? Math.max(frame[i], frame[i+1], frame[i+2]) : frame[i];
                    }
                    x: Math.round(index * pitch) + 1
                    width: Math.max(1, Math.round((index + 1) * pitch) - x - 1)
                    anchors.verticalCenter: parent.verticalCenter
                    height: Math.max(2, parent.height * level)
                    radius: Math.min(2, width / 2)
                    color: visualizer.accent
                    opacity: 0.42 + 0.58 * Math.min(1, level * 2)
                    Behavior on height { NumberAnimation { duration: Theme.animationMs(48, "visualizer"); easing.type: Easing.OutQuad } }
                }
            }
        }
    }
}
