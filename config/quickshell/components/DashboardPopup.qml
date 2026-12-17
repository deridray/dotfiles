import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import "../services"

PanelWindow {
    id: popup

    property bool open: false
    property var targetScreen: null
    signal closedByPopup()
    signal openControlRequested(string tab)
    signal openSettingsRequested()
    signal openPowerRequested()
    signal lockRequested()

    anchors {
        top: true
        left: true
        right: true
        bottom: true
    }

    visible: open
    color: "transparent"
    screen: targetScreen

    WlrLayershell.namespace: "quickshell-dashboard"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: popup.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore

    onOpenChanged: {
        if (open) {
            SystemStats.dashboards++;
            brightnessReadProc.running = true;
            card.enter();
            card.forceActiveFocus();
        } else {
            SystemStats.dashboards--;
        }
    }

    Component.onDestruction: {
        if (open) SystemStats.dashboards--;
    }

    readonly property PwNode sink: open ? Pipewire.defaultAudioSink : null
    PwObjectTracker {
        objects: popup.sink ? [popup.sink] : []
    }
    readonly property bool audioReady: sink !== null && sink.ready && sink.audio !== null && !isNaN(sink.audio.volume)
    readonly property int volumePct: audioReady ? Math.round(Math.min(1.0, Math.max(0.0, sink.audio.volume)) * 100) : 0
    readonly property bool audioMuted: audioReady ? sink.audio.muted : false

    property int brightnessPct: -1

    Process {
        id: brightnessReadProc
        command: ["brightnessctl", "-m", "info"]
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: line => {
                const parts = line.trim().split(",");
                if (parts.length >= 4) {
                    const val = parseInt(parts[3].replace("%", ""), 10);
                    if (!isNaN(val)) popup.brightnessPct = val;
                }
            }
        }
    }

    readonly property var activePlayer: open ? MediaService.player : null

    SystemClock {
        id: liveClock
        enabled: popup.open
        precision: SystemClock.Seconds
    }

    // Click outside to dismiss
    MouseArea {
        anchors.fill: parent
        onClicked: popup.closedByPopup()
    }

    PanelCard {
        id: card
        section: "dashboard"
        x: Theme.panelOffset(parent.width - width, Theme.layout.dashboardX || 0, Theme.marginFor(section))
        y: Theme.panelOffset(parent.height - height, Theme.bottomBar ? 2 : 1, Theme.barHeight + 4)
        readonly property int inset: Math.max(12, Theme.paddingFor(section) * 2)
        width: Math.min(parent.width - 16, Math.max(460, Theme.fontSizeFor(section) * 36) + inset * 2)
        implicitHeight: contentCol.implicitHeight + inset * 2
        focus: popup.open

        Keys.onEscapePressed: popup.closedByPopup()
        Keys.onPressed: event => {
            if (event.modifiers !== Qt.NoModifier || event.isAutoRepeat) return;
            switch (event.key) {
            case Qt.Key_M: popup.toggleMute(); break;
            case Qt.Key_D: NotifService.toggleDnd(); break;
            case Qt.Key_S: popup.openSettingsRequested(); break;
            case Qt.Key_Space: MediaService.toggle("dashboard"); break;
            default: return;
            }
            event.accepted = true;
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onClicked: mouse => mouse.accepted = true
            onWheel: wheel => wheel.accepted = true
        }

        ColumnLayout {
            id: contentCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: card.inset
            spacing: Math.max(2, Theme.spacingFor("dashboard"))

            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                DashMono { text: "> status"; color: Theme.primary; font.bold: true }
                Item { Layout.fillWidth: true }
                DashMono {
                    text: Qt.formatDateTime(liveClock.date, "ddd, dd MMM yyyy")
                    color: Theme.textOnSurfaceVariant
                }
                DashMono { text: Qt.formatDateTime(liveClock.date, "HH:mm:ss"); font.bold: true }
            }

            DashRule {}

            DashMeter {
                label: "cpu"
                value: SystemStats.cpuUsage
                detail: SystemStats.logicalCpus ? SystemStats.logicalCpus + " threads" : ""
            }
            DashMeter {
                label: "ram"
                value: SystemStats.ramPercent
                detail: popup.gib(SystemStats.ramUsedMb, SystemStats.ramTotalMb)
            }
            DashMeter {
                label: "gpu"
                value: SystemStats.gpuAvailable ? SystemStats.gpuUsage : -1
                detail: !SystemStats.gpuAvailable ? "unavailable"
                    : (SystemStats.gpuTempC >= 0 ? Math.round(SystemStats.gpuTempC) + "°C  " : "")
                        + popup.gib(SystemStats.gpuMemUsedMb, SystemStats.gpuMemTotalMb)
            }

            DashRule {}

            DashMeter {
                label: "vol"
                value: popup.audioReady ? popup.volumePct : -1
                editable: popup.audioReady
                accent: popup.audioMuted ? Theme.error : Theme.primary
                action: popup.audioReady ? (popup.audioMuted ? "[m] unmute" : "[m] mute") : ""
                detail: popup.audioReady ? "" : "no output"
                onActivated: popup.toggleMute()
                onEdited: pct => {
                    if (popup.audioReady) popup.sink.audio.volume = pct / 100;
                }
            }
            DashMeter {
                visible: popup.brightnessPct >= 0
                label: "screen"
                value: popup.brightnessPct
                editable: true
                detail: "brightness"
                onEdited: pct => {
                    popup.brightnessPct = Math.max(5, pct);
                    if (!brightnessTimer.running) brightnessTimer.start();
                }
            }
            RowLayout {
                Layout.fillWidth: true
                visible: PowerProfiles.profile !== undefined
                DashMono { text: "profile" }
                Item { Layout.fillWidth: true }
                DashCommand {
                    text: PowerProfiles.profile === PowerProfile.PowerSaver ? "power-saver ↻"
                        : PowerProfiles.profile === PowerProfile.Performance ? "performance ↻" : "balanced ↻"
                    onTriggered: {
                        if (PowerProfiles.profile === PowerProfile.PowerSaver)
                            PowerProfiles.profile = PowerProfile.Balanced;
                        else if (PowerProfiles.profile === PowerProfile.Balanced && PowerProfiles.hasPerformanceProfile)
                            PowerProfiles.profile = PowerProfile.Performance;
                        else
                            PowerProfiles.profile = PowerProfile.PowerSaver;
                    }
                }
            }

            DashRule { visible: popup.activePlayer !== null }
            RowLayout {
                visible: popup.activePlayer !== null
                Layout.fillWidth: true
                spacing: 12
                Rectangle {
                    Layout.preferredWidth: 72
                    Layout.preferredHeight: 72
                    color: Theme.surfaceContainer
                    clip: true
                    Image {
                        id: cover
                        anchors.fill: parent
                        source: popup.activePlayer?.trackArtUrl || ""
                        sourceSize: Qt.size(160, 160)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        opacity: status === Image.Ready ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 150 } }
                    }
                    DashMono {
                        anchors.centerIn: parent
                        visible: cover.status !== Image.Ready
                        text: "󰎆"
                        font.pixelSize: 30
                        color: Theme.primary
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    spacing: 3
                    DashMono {
                        Layout.fillWidth: true
                        text: popup.activePlayer?.trackTitle || "Unknown track"
                        font.bold: true
                    }
                    DashMono {
                        Layout.fillWidth: true
                        text: popup.activePlayer?.trackArtist || popup.activePlayer?.trackAlbum || ""
                        color: Theme.textOnSurfaceVariant
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        DashCommand {
                            visible: MediaService.players.length > 1
                            Layout.preferredWidth: 22
                            horizontalAlignment: Text.AlignHCenter
                            text: "❮"
                            onTriggered: MediaService.cycle(-1, "dashboard")
                        }
                        DashMono {
                            Layout.maximumWidth: Math.max(45, parent.width * 0.38)
                            text: popup.activePlayer?.identity || "media"
                            color: Theme.primary
                        }
                        DashCommand {
                            visible: MediaService.players.length > 1
                            Layout.preferredWidth: 22
                            horizontalAlignment: Text.AlignHCenter
                            text: "❯"
                            onTriggered: MediaService.cycle(1, "dashboard")
                        }
                        Item { Layout.fillWidth: true }
                        DashCommand {
                            text: "prev"
                            enabled: !!popup.activePlayer?.canGoPrevious
                            onTriggered: MediaService.skip(-1, "dashboard")
                        }
                        DashCommand {
                            text: MediaService.isPlaying ? "pause" : "play"
                            enabled: !!popup.activePlayer?.canTogglePlaying
                            onTriggered: MediaService.toggle("dashboard")
                        }
                        DashCommand {
                            text: "next"
                            enabled: !!popup.activePlayer?.canGoNext
                            onTriggered: MediaService.skip(1, "dashboard")
                        }
                    }
                }
            }

            DashRule {}

            RowLayout {
                Layout.fillWidth: true
                DashCommand {
                    text: NotifService.dnd ? "[d] dnd:on" : "[d] dnd:off"
                    onTriggered: NotifService.toggleDnd()
                }
                Item { Layout.fillWidth: true }
                DashCommand { text: "[s] settings"; onTriggered: popup.openSettingsRequested() }
                Item { Layout.fillWidth: true }
                DashCommand {
                    text: "󰌾 lock"
                    onTriggered: popup.lockRequested()
                }
                Item { Layout.fillWidth: true }
                DashCommand {
                    text: "󰐥 power"
                    onTriggered: popup.openPowerRequested()
                }
            }
        }
    }

    function gib(used: real, total: real): string {
        return (used / 1024).toFixed(1) + "/" + (total / 1024).toFixed(1) + " GiB";
    }

    function toggleMute(): void {
        if (audioReady) sink.audio.muted = !sink.audio.muted;
    }

    // Coalesce drag events before launching brightnessctl.
    Timer {
        id: brightnessTimer
        interval: 60
        onTriggered: Quickshell.execDetached(["brightnessctl", "set", popup.brightnessPct + "%"])
    }
}
