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
    readonly property var look: Theme.overrideFor("lockScreen")
    readonly property bool boxed: options.lockBox !== 1
    readonly property bool typingMotion: motion && options.lockTyping !== 1
    property real exitProgress: 0
    property real entrance: 0
    NumberAnimation on entrance {
        running: view.motion
        from: 0
        to: 1
        duration: Theme.animationMs(330, "lockScreen")
        easing.type: Easing.OutCubic
    }
    readonly property bool blur: !options.lockBackdrop
    readonly property var battery: UPower.displayDevice
    readonly property bool showBattery: options.lockBattery !== 1 && battery?.ready && battery.isPresent
    property string fallbackWallpaper: ""
    readonly property string wallpaperPath: Theme.currentWallpaper || fallbackWallpaper
    readonly property var player: options.lockMedia === 1
        ? Mpris.players.values.find(p => p.playbackState === MprisPlaybackState.Playing) ?? null : null
    color: Theme.background

    function fileUrl(path: string): string {
        if (!path) return "";
        const expanded = path.replace(/^~\//, Quickshell.env("HOME") + "/");
        return "file://" + expanded.split("/").map(encodeURIComponent).join("/");
    }

    function resetInput() { password.clear() }
    function reject() {
        resetInput();
        if (motion) shake.restart();
    }

    FileView {
        path: Quickshell.env("HOME") + "/.config/hypr/extra/hyprland-colors.lua"
        printErrors: false
        onLoaded: {
            const match = text().match(/^image[ \t]*=[ \t]*["']([^"']+)["']/m);
            view.fallbackWallpaper = match ? match[1] : "";
        }
    }
    Image {
        id: wallpaper
        anchors.fill: parent
        asynchronous: true
        scale: view.motion && view.options.lockZoom !== 1
            ? 1 + 0.04 * (1 - view.entrance) + 0.025 * view.exitProgress : 1
        source: visible && view.width > 0 ? view.fileUrl(view.wallpaperPath) : ""
        sourceSize.width: view.blur ? 720 : Math.ceil(view.width)
        fillMode: Image.PreserveAspectCrop
        visible: view.options.lockBackdrop !== 2
        layer.enabled: visible && view.blur && GraphicsInfo.api !== GraphicsInfo.Software
        layer.effect: MultiEffect {
            blurEnabled: true
            blur: Number(view.look.blurStrength ?? 0.85)
            blurMax: 48
        }
    }
    Rectangle {
        anchors.fill: parent
        color: Theme.background
        // Keep the solid background until the wallpaper is ready to fade in.
        opacity: wallpaper.status === Image.Ready
            ? Number(view.look.shade ?? 0.52) : 1
        Behavior on opacity {
            enabled: view.motion && wallpaper.status === Image.Ready
            NumberAnimation { duration: Theme.animationMs(320, "lockScreen"); easing.type: Easing.InOutSine }
        }
    }

    SystemClock {
        id: clock
        precision: view.options.lockTime !== 1 && view.options.lockClock === 1 ? SystemClock.Seconds : SystemClock.Minutes
    }
    component Label: Text {
        width: parent.width
        color: Theme.textOnSurfaceVariant
        textFormat: Text.PlainText
        elide: Text.ElideRight
        horizontalAlignment: Text.AlignHCenter
        style: view.boxed ? Text.Normal : Text.Raised
        styleColor: "#99000000"
        font.family: view.look.font || Theme.monoFamily
        font.pixelSize: Theme.fontSizeFor("lockScreen")
        font.weight: Theme.fontWeightFor("lockScreen")
    }

    Rectangle {
        id: card
        readonly property real inset: 20 + Theme.paddingFor("lockScreen")
        readonly property real clearance: 2 * Theme.marginFor("lockScreen")
        readonly property real fit: Math.min([1, 0.85, 1.2][view.options.lockScale || 0],
            view.width / (width + clearance), view.height / (height + clearance))
        readonly property real entering: view.motion ? 1 - view.entrance : 0
        width: 438
        height: body.height + 2 * inset
        radius: Theme.radiusFor("lockScreen")
        color: view.boxed ? Qt.alpha(Theme.surfaceLow, Theme.surfaceOpacityFor("lockScreen")) : "transparent"
        border.width: view.boxed && view.options.lockOutline !== 1 ? 1 : 0
        border.color: Theme.outlineVariant
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: [0, -1, 1][view.options.lockAlign || 0]
            * Math.max(0, (view.width - clearance - width * fit) * 0.36)
        opacity: (1 - entering) * (1 - view.exitProgress)
        scale: fit * (1 - 0.04 * entering - 0.035 * view.exitProgress)
        transform: Translate { y: 16 * card.entering - 12 * view.exitProgress }

        Column {
            id: body
            anchors.centerIn: parent
            width: parent.width - 2 * card.inset
            spacing: 10 + Theme.spacingFor("lockScreen")
            Label {
                id: userHeader
                visible: Theme.headerVisible("lockScreen")
                text: "󰌾  " + Quickshell.env("USER")
                color: Theme.primary
            }
            Rectangle { visible: view.boxed && userHeader.visible; width: parent.width; height: 1; color: Theme.outlineVariant }
            Label {
                visible: view.options.lockTime !== 1
                fontSizeMode: Text.HorizontalFit
                text: Qt.formatTime(clock.date, ["HH:mm", "HH:mm:ss", "h:mm AP"][view.options.lockClock || 0])
                font.pixelSize: view.options.lockClock ? 62 : 78
                color: Theme.primary
            }
            Label { visible: view.options.lockDate !== 1; text: Qt.formatDate(clock.date, "dddd  ·  d MMMM yyyy") }
            Rectangle {
                id: field
                width: parent.width
                height: 48
                color: view.options.lockField === 1 ? "transparent" : Theme.surfaceContainer
                radius: Math.min(24, card.radius)
                property real pulse: 0
                SequentialAnimation {
                    id: typing
                    NumberAnimation { target: field; property: "pulse"; to: 1; duration: Theme.animationMs(45, "lockScreen"); easing.type: Easing.OutQuad }
                    NumberAnimation { target: field; property: "pulse"; to: 0; duration: Theme.animationMs(165, "lockScreen"); easing.type: Easing.OutCubic }
                }
                Rectangle {
                    anchors.fill: parent
                    radius: field.radius
                    color: Theme.primary
                    opacity: view.options.lockField === 1 ? 0 : 0.08 * field.pulse
                }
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
                    scale: 1 + 0.045 * field.pulse
                    onTextChanged: {
                        if (length) {
                            expiry.restart();
                            if (view.typingMotion && view.ready) typing.restart();
                        } else {
                            expiry.stop();
                            typing.stop();
                            field.pulse = 0;
                        }
                    }
                    Timer { id: expiry; interval: 30000; onTriggered: password.clear() }
                }
                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.horizontalCenter: parent.horizontalCenter
                    height: 2 + field.pulse
                    width: Math.min(parent.width - 24, 32 + 20 * password.length)
                    color: Theme.primary
                    Behavior on width {
                        enabled: view.typingMotion
                        NumberAnimation { duration: Theme.animationMs(135, "lockScreen"); easing.type: Easing.OutCubic }
                    }
                }
            }
            Row {
                visible: view.options.lockLayout !== 1 || view.options.lockCaps !== 1
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 20
                Label {
                    width: implicitWidth
                    visible: view.options.lockLayout !== 1
                    text: "  " + (KeyboardState.code || "—")
                    color: layoutMouse.containsMouse ? Theme.textOnSurface : Theme.primary
                    Accessible.role: Accessible.Button
                    Accessible.name: "Switch keyboard layout, " + KeyboardState.layoutName
                    Accessible.onPressAction: KeyboardState.nextLayout()
                    MouseArea {
                        id: layoutMouse
                        anchors.fill: parent
                        anchors.margins: -6
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            KeyboardState.nextLayout();
                            password.forceActiveFocus();
                        }
                    }
                }
                Label {
                    width: implicitWidth
                    visible: view.options.lockCaps !== 1
                    text: "  caps lock  " + (KeyboardState.caps < 0 ? "—" : KeyboardState.caps ? "on" : "off")
                    color: KeyboardState.caps === 1 ? Theme.primary : Theme.textOnSurfaceVariant
                    Behavior on color {
                        enabled: view.motion
                        ColorAnimation { duration: Theme.animationMs(120, "lockScreen") }
                    }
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
