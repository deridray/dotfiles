import QtQuick
import "../services"

Item {
    id: module
    signal requested()
    readonly property int mode: Recorder.options.displayMode ?? 0
    readonly property bool icons: Theme.iconsFor("recorder")
    visible: Recorder.busy || Recorder.options.alwaysShow === true
    implicitWidth: content.implicitWidth + Theme.paddingFor("recorder") * 2
    implicitHeight: Theme.barHeight - 8
    ModuleLine { hovered: mouse.containsMouse }
    Row {
        id: content
        anchors.centerIn: parent
        layoutDirection: module.mode === 1 ? Qt.RightToLeft : Qt.LeftToRight
        spacing: Theme.spacingFor("recorder")
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: module.icons && module.mode !== 3 && !Theme.formatHasIcon("recorder")
            text: Recorder.busy ? Recorder.icon : ""
            color: Recorder.active && !Recorder.paused && !Recorder.replay ? Theme.error : Theme.accentFor("recorder")
            font.family: Theme.monoFamily
            font.pixelSize: Theme.iconSizeFor("recorder")
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: Theme.hasFormat("recorder") || !module.icons || module.mode !== 2
            text: Theme.formatText("recorder", {
                state: Recorder.state, time: Recorder.elapsed, icon: Recorder.busy ? Recorder.icon : ""
            }, Recorder.active ? (Recorder.paused ? "paused" : Recorder.elapsed) : Recorder.busy ? Recorder.state : "rec")
            textFormat: Text.PlainText
            color: Theme.textOnSurface
            font.family: Theme.fontFor("recorder")
            font.pixelSize: Theme.fontSizeFor("recorder")
            font.weight: Theme.fontWeightFor("recorder")
            width: Math.min(implicitWidth, Theme.maxWidthFor("recorder", 220))
            elide: Text.ElideRight
        }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        onClicked: event => {
            if (event.button === Qt.LeftButton || !Recorder.active) module.requested();
            else if (event.button === Qt.MiddleButton) Recorder.stop();
            else if (Recorder.replay) Recorder.saveReplay();
            else if (Recorder.streaming) Recorder.toggleExtra();
            else Recorder.pause();
        }
    }
}
