import QtQuick
import "../services"

Item {
    id: root
    signal dashboardRequested()
    readonly property var player: MediaService.barPlayer
    readonly property int mode: Theme.overrideFor("media").displayMode ?? 0
    visible: !!player
    implicitWidth: row.implicitWidth + Theme.paddingFor("media") * 2
    implicitHeight: Theme.barHeight - 8

    ModuleLine { hovered: mouse.containsMouse }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.spacingFor("media")
        layoutDirection: root.mode === 1 ? Qt.RightToLeft : Qt.LeftToRight
        scale: 1

        Item {
            id: previousButton
            z: 2
            width: 32
            height: 32
            visible: !!root.player?.canGoPrevious
            Text {
                anchors.centerIn: parent
                text: "󰒮"
                color: previousMouse.containsMouse ? Theme.primary : Theme.textOnSurfaceVariant
                font.family: Theme.monoFamily
                font.pixelSize: Theme.px("media", 17)
            }
            MouseArea {
                id: previousMouse
                z: 2
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: MediaService.skip(-1, "media")
            }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: Theme.iconsFor("media") && root.mode !== 3
            text: MediaService.isPlaying ? "󰏤" : "󰐊"
            color: Theme.primary
            font.family: Theme.monoFamily
            font.pixelSize: Theme.px("media", 16)
        }
        Item {
            id: nextButton
            z: 2
            width: 32
            height: 32
            visible: !!root.player?.canGoNext
            Text {
                anchors.centerIn: parent
                text: "󰒭"
                color: nextMouse.containsMouse ? Theme.primary : Theme.textOnSurfaceVariant
                font.family: Theme.monoFamily
                font.pixelSize: Theme.px("media", 17)
            }
            MouseArea {
                id: nextMouse
                z: 2
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: MediaService.skip(1, "media")
            }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.mode !== 2 || !Theme.iconsFor("media")
            text: root.player?.trackTitle || root.player?.identity || ""
            textFormat: Text.PlainText
            width: Math.min(implicitWidth, 196)
            elide: Text.ElideRight
            maximumLineCount: 1
            font.family: Theme.fontFor("media")
            font.pixelSize: Theme.fontSizeFor("media")
            color: MediaService.isPlaying ? Theme.textOnSurface : Theme.textOnSurfaceVariant
        }
    }
    MouseArea {
        id: mouse
        z: -1
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: event => {
            if (event.button === Qt.MiddleButton)
                MediaService.cycle(1);
            else if (event.button === Qt.RightButton)
                MediaService.skip(1, "media");
            else if (!root.player?.canTogglePlaying)
                root.dashboardRequested();
            else MediaService.toggle("media");
        }
    }
}
