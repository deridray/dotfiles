import QtQuick
import "../services"

Item {
    id: root
    signal dashboardRequested()
    readonly property var player: MediaService.player
    readonly property int mode: Theme.overrideFor("media").displayMode ?? 0
    visible: !!player
    implicitWidth: row.implicitWidth + Theme.paddingFor("media") * 2
    implicitHeight: Theme.barHeight - 8

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.spacingFor("media")
        layoutDirection: root.mode === 1 ? Qt.RightToLeft : Qt.LeftToRight
        scale: 1

        Item {
            id: previousButton
            z: 2
            width: Number(Theme.overrideFor("media").controlSize ?? 32)
            height: width
            visible: !!root.player?.canGoPrevious
            Text {
                anchors.centerIn: parent
                text: "󰒮"
                color: Theme.textOnSurfaceVariant
                font.family: Theme.monoFamily
                font.pixelSize: Theme.px("media", Theme.iconSizeFor("media") + 1)
            }
            MouseArea {
                id: previousMouse
                z: 2
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: MediaService.skip(-1)
            }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: Theme.iconsFor("media") && root.mode !== 3 && !Theme.formatHasIcon("media")
            text: MediaService.isPlaying ? "" : ""
            color: Theme.accentFor("media")
            font.family: Theme.barIconFamily
            width: Math.ceil(font.pixelSize * 0.875)
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: Theme.px("media", Theme.iconSizeFor("media"))
        }
        Item {
            id: nextButton
            z: 2
            width: Number(Theme.overrideFor("media").controlSize ?? 32)
            height: width
            visible: !!root.player?.canGoNext
            Text {
                anchors.centerIn: parent
                text: "󰒭"
                color: Theme.textOnSurfaceVariant
                font.family: Theme.monoFamily
                font.pixelSize: Theme.px("media", Theme.iconSizeFor("media") + 1)
            }
            MouseArea {
                id: nextMouse
                z: 2
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: MediaService.skip(1)
            }
        }
        Item {
            id: titleViewport
            anchors.verticalCenter: parent.verticalCenter
            visible: Theme.hasFormat("media") || root.mode !== 2 || !Theme.iconsFor("media")
            readonly property string title: Theme.formatText("media", {
                title: root.player?.trackTitle || "",
                artist: root.player?.trackArtist || "",
                album: root.player?.trackAlbum || "",
                player: root.player?.identity || "",
                state: MediaService.isPlaying ? "playing" : "paused",
                icon: MediaService.isPlaying ? "" : ""
            }, root.player?.trackTitle || root.player?.identity || "")
            width: Math.min(Math.ceil(metrics.advanceWidth), Theme.maxWidthFor("media", 196))
            height: Math.max(metrics.height, Theme.barHeight - 8)
            clip: true
            readonly property var letters: Array.from(title + "   ")
            property int offset: 0
            readonly property bool smooth: Theme.overrideFor("media").smoothScroll === true
            readonly property bool scrolling: visible && marquee.stepMs > 0 && metrics.advanceWidth > width
            property real progress: 0
            onTitleChanged: {
                offset = 0
                if (glide.running) glide.restart()
            }
            TextMetrics {
                id: metrics
                text: titleViewport.title
                font: scrollingTitle.font
            }
            TextMetrics {
                id: cycle
                text: titleViewport.title + "   "
                font: scrollingTitle.font
            }
            NumberAnimation {
                id: glide
                target: titleViewport
                property: "progress"
                from: 0
                to: 1
                loops: Animation.Infinite
                duration: marquee.interval * titleViewport.letters.length
                running: titleViewport.scrolling && titleViewport.smooth
                onDurationChanged: if (running) restart()
            }
            Timer {
                id: marquee
                readonly property int stepMs: Theme.animationMs(1000 / Theme.mediaScrollSpeed, "media")
                interval: Math.max(40, stepMs)
                running: titleViewport.scrolling && !titleViewport.smooth
                repeat: true
                onRunningChanged: if (!running) titleViewport.offset = 0
                onTriggered: titleViewport.offset = (titleViewport.offset + 1) % titleViewport.letters.length
            }
            Text {
                id: scrollingTitle
                anchors.verticalCenter: parent.verticalCenter
                x: glide.running ? -cycle.advanceWidth * titleViewport.progress : 0
                text: {
                    if (glide.running) return cycle.text + titleViewport.title;
                    if (!marquee.running) return titleViewport.title;
                    const letters = titleViewport.letters;
                    return letters.slice(titleViewport.offset).join("") + titleViewport.title + "   ";
                }
                textFormat: Text.PlainText
                font.family: Theme.formatHasIcon("media") ? Theme.monoFamily : Theme.fontFor("media")
                font.pixelSize: Theme.fontSizeFor("media")
                font.weight: Theme.fontWeightFor("media")
                color: MediaService.isPlaying ? Theme.textOnSurface : Theme.textOnSurfaceVariant
            }
        }
    }
    MouseArea {
        id: mouse
        z: -1
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: event => {
            if (event.button === Qt.MiddleButton)
                MediaService.cycle(1);
            else if (event.button === Qt.RightButton)
                MediaService.skip(1);
            else if (!root.player?.canTogglePlaying)
                root.dashboardRequested();
            else MediaService.toggle();
        }
    }
}
