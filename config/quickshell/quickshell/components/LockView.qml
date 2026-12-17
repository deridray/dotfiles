import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import Quickshell.Services.Mpris
import "../services"

Rectangle {
    id: view
    required property bool ready
    required property string prompt
    signal submit(string value)
    readonly property var options: Theme.layout
    readonly property bool motion: options.lockMotion !== 1
    readonly property bool blur: !options.lockBackdrop
    readonly property var battery: UPower.displayDevice
    readonly property bool showBattery: options.lockBattery !== 1 && battery?.ready && battery.isPresent
    readonly property var player: options.lockMedia === 1
        ? Mpris.players.values.find(p => p.playbackState === MprisPlaybackState.Playing) ?? null : null
    color: Theme.background

    function resetInput() { password.clear() }
    function reject() {
        resetInput();
        if (motion) shake.restart();
    }

    FileView {
        path: Quickshell.env("HOME") + "/.config/waypaper/config.ini"
        printErrors: false
        onLoaded: {
            const match = text().match(/^wallpaper[ \t]*=[ \t]*(.+)$/m);
            if (!match) return;
            const file = match[1].trim().replace(/^~\//, Quickshell.env("HOME") + "/");
            wallpaper.source = "file://" + file.split("/").map(encodeURIComponent).join("/");
        }
    }
    Image {
        id: wallpaper
        anchors.fill: parent
        asynchronous: true
        sourceSize.width: view.blur ? 720 : Math.ceil(view.width)
        fillMode: Image.PreserveAspectCrop
        visible: view.options.lockBackdrop !== 2
        layer.enabled: visible && view.blur && GraphicsInfo.api !== GraphicsInfo.Software
        layer.effect: MultiEffect { blurEnabled: true; blur: 0.85; blurMax: 48 }
    }
    Rectangle { anchors.fill: parent; color: Theme.background; opacity: 0.52 }

    SystemClock {
        id: clock
        precision: view.options.lockClock === 1 ? SystemClock.Seconds : SystemClock.Minutes
    }
    component Label: Text {
        width: parent.width
        color: Theme.textOnSurfaceVariant
        textFormat: Text.PlainText
        elide: Text.ElideRight
        horizontalAlignment: Text.AlignHCenter
        font.family: Theme.monoFamily
        font.pixelSize: 14
    }

    Rectangle {
        id: card
        width: 438
        height: body.height + 56
        radius: Theme.globalRadius
        color: Qt.alpha(Theme.surfaceLow, 0.95)
        border.color: Theme.outlineVariant
        scale: Math.min([1, 0.85, 1.2][view.options.lockScale || 0],
                        view.width / (width + 32), view.height / (height + 32))
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: [0, -1, 1][view.options.lockAlign || 0]
            * Math.max(0, (view.width - width * scale) * 0.36)
        Component.onCompleted: if (view.motion) enter.start()
        ParallelAnimation {
            id: enter
            NumberAnimation { target: card; property: "opacity"; from: 0; to: 1; duration: 240 }
            NumberAnimation { target: card; property: "anchors.verticalCenterOffset"; from: 30; to: 0; duration: 380; easing.type: Easing.OutCubic }
        }

        Column {
            id: body
            anchors.centerIn: parent
            width: parent.width - 56
            spacing: 14
            Label {
                text: "󰌾  " + Quickshell.env("USER") + "  /  session locked"
                color: Theme.primary
                horizontalAlignment: Text.AlignLeft
            }
            Rectangle { width: parent.width; height: 1; color: Theme.outlineVariant }
            Label {
                text: Qt.formatTime(clock.date, ["HH:mm", "HH:mm:ss", "h:mm AP"][view.options.lockClock || 0])
                font.pixelSize: view.options.lockClock ? 62 : 78
                color: Theme.primary
                onTextChanged: if (view.motion && view.options.lockClock !== 1) tick.restart()
                NumberAnimation { id: tick; target: parent; property: "opacity"; from: 0.65; to: 1; duration: 320 }
            }
            Label { text: Qt.formatDate(clock.date, "dddd  ·  d MMMM yyyy") }
            Rectangle {
                width: parent.width
                height: 48
                color: Theme.surfaceContainer
                radius: Math.min(24, Theme.globalRadius)
                transform: Translate {
                    id: offset
                    SequentialAnimation on x {
                        id: shake
                        running: false
                        NumberAnimation { to: -8; duration: 50 }
                        NumberAnimation { to: 7; duration: 80 }
                        NumberAnimation { to: -3; duration: 65 }
                        NumberAnimation { to: 0; duration: 55 }
                    }
                }
                Label {
                    anchors.centerIn: parent
                    width: parent.width - 24
                    visible: !password.length
                    text: view.prompt
                    color: shake.running ? Theme.error : Theme.textOnSurfaceVariant
                }
                TextInput {
                    id: password
                    anchors.fill: parent
                    anchors.margins: 8
                    horizontalAlignment: TextInput.AlignHCenter
                    verticalAlignment: TextInput.AlignVCenter
                    color: Theme.textOnSurface
                    font.pixelSize: 18
                    focus: true
                    clip: true
                    cursorVisible: false
                    echoMode: TextInput.Password
                    passwordMaskDelay: 0
                    inputMethodHints: Qt.ImhHiddenText | Qt.ImhNoPredictiveText | Qt.ImhSensitiveData
                    readOnly: !view.ready
                    onAccepted: if (length) view.submit(text)
                    Keys.onEscapePressed: clear()
                    onTextChanged: expiry.restart()
                    Timer { id: expiry; interval: 30000; onTriggered: password.clear() }
                }
                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.horizontalCenter: parent.horizontalCenter
                    height: 2
                    width: password.length ? parent.width - 24 : 32
                    color: Theme.primary
                    Behavior on width { enabled: view.motion; NumberAnimation { duration: 185; easing.type: Easing.OutCubic } }
                }
            }
            Label {
                visible: view.options.lockStats !== 1 || view.showBattery
                text: [
                    view.options.lockStats !== 1 ? " " + Math.round(SystemStats.cpuUsage) + "%     " + Math.round(SystemStats.ramPercent) + "%" : "",
                    view.showBattery ? " " + Math.round(view.battery.percentage * (view.battery.percentage <= 1 ? 100 : 1)) + "%" : ""
                ].filter(Boolean).join("    ")
            }
            Label {
                visible: !!view.player?.trackTitle
                text: "  " + (view.player?.trackTitle ?? "")
                color: Theme.primary
            }
        }
    }
}
