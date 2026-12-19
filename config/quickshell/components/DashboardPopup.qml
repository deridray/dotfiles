import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import "../services"

BarOverlay {
    id: popup

    layerName: "quickshell-dashboard"
    panel: card
    onDismissed: closedByPopup()
    property var targetScreen: null
    signal closedByPopup
    signal openControlRequested(string tab)
    signal openSettingsRequested
    signal openRecorderRequested
    signal openPowerRequested
    signal lockRequested

    visible: open || card.reveal > 0
    screen: targetScreen

    onOpenChanged: {
        if (open) {
            SystemStats.dashboards++;
            card.enter();
            card.forceActiveFocus();
        } else {
            SystemStats.dashboards--;
            card.leave();
        }
    }

    Component.onDestruction: {
        if (open)
            SystemStats.dashboards--;
    }

    readonly property PwNode sink: visible ? Pipewire.defaultAudioSink : null
    PwObjectTracker {
        objects: popup.sink ? [popup.sink] : []
    }
    readonly property bool audioReady: sink !== null && sink.ready && sink.audio !== null && !isNaN(sink.audio.volume)
    readonly property int volumePct: audioReady ? Math.round(Math.min(1.0, Math.max(0.0, sink.audio.volume)) * 100) : 0
    readonly property bool audioMuted: audioReady ? sink.audio.muted : false

    readonly property var activePlayer: visible ? MediaService.player : null
    readonly property var dashboardOptions: Theme.overrideFor("dashboard")

    SystemClock {
        id: liveClock
        enabled: popup.open && card.attached && popup.dashboardOptions.showDate !== false
        precision: SystemClock.Seconds
    }

    PanelCard {
        id: card
        output: popup.screen
        keepBar: Theme.keepBarFor(islandId)
        section: "dashboard"
        sourceModule: "clock"
        x: island ? islandX : Theme.panelOffset(parent.width - width, Theme.layout.dashboardX || 0, Theme.marginFor(section))
        y: island ? islandY : Theme.panelOffset(parent.height - height, Theme.bottomBar ? 2 : 1, Theme.barHeight + 4)
        readonly property int inset: Math.max(12, Theme.paddingFor(section) * 2)
        width: Math.min(parent.width - 16, Math.max(460, Theme.fontSizeFor(section) * 36) + inset * 2)
        implicitHeight: contentCol.implicitHeight + inset * 2
        height: Math.min(implicitHeight, Math.max(0, parent.height - Theme.barHeight - 24))
        focus: popup.open

        Keys.onPressed: event => {
            switch (Keybindings.action("Dashboard",event)) {
            case "close": popup.closedByPopup(); break;
            case "mute": popup.toggleMute(); break;
            case "dnd": NotifService.toggleDnd(); break;
            case "settings": popup.openSettingsRequested(); break;
            case "playPause": MediaService.toggle(); break;
            case "previousTrack": MediaService.skip(-1); break;
            case "nextTrack": MediaService.skip(1); break;
            case "previousSession": MediaService.cycle(-1); break;
            case "nextSession": MediaService.cycle(1); break;
            case "caffeine": PowerService.caffeine = !PowerService.caffeine; break;
            case "lock": popup.lockRequested(); break;
            case "recorder": popup.openRecorderRequested(); break;
            case "power": popup.openPowerRequested(); break;
            }
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onClicked: mouse => mouse.accepted = true
            onWheel: wheel => wheel.accepted = true
        }

        Flickable {
            anchors.fill: parent
            anchors.margins: card.inset
            clip: true
            contentWidth: width
            contentHeight: contentCol.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            interactive: contentHeight > height
            Loader {
                id: contentCol
                active: popup.visible
                width: parent.width
                sourceComponent: ColumnLayout {
                    spacing: Math.max(2, Theme.spacingFor("dashboard"))

                    RowLayout {
                        id: dateHeader
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: popup.closedByPopup() }
                        visible: card.attached && popup.dashboardOptions.showDate !== false
                        Layout.fillWidth: true
                        spacing: 10
                        DashMono {
                            Layout.alignment: Qt.AlignHCenter
                            text: Qt.formatDateTime(liveClock.date, "ddd, dd MMM yyyy")
                            color: Theme.textOnSurfaceVariant
                        }
                        DashMono {
                            Layout.alignment: Qt.AlignHCenter
                            text: Qt.formatDateTime(liveClock.date, "HH:mm:ss")
                            font.bold: true
                        }
                        Item { Layout.fillWidth: true }
                        Item { Layout.fillWidth: true }
                    }

                    DashRule { visible: dateHeader.visible }

                    ColumnLayout {
                        visible: popup.dashboardOptions.showCpu !== false
                            || popup.dashboardOptions.showRam !== false
                            || popup.dashboardOptions.showGpu !== false
                        DashMeter {
                            visible: popup.dashboardOptions.showCpu !== false
                            label: "cpu"
                            value: SystemStats.cpuUsage
                            detail: SystemStats.logicalCpus ? SystemStats.logicalCpus + " threads" : ""
                        }
                        DashMeter {
                            visible: popup.dashboardOptions.showRam !== false
                            label: "memory"
                            value: SystemStats.ramPercent
                            detail: popup.gib(SystemStats.ramUsedMb, SystemStats.ramTotalMb)
                        }
                        DashMeter {
                            visible: popup.dashboardOptions.showGpu !== false
                            label: "gpu"
                            value: SystemStats.gpuAvailable ? SystemStats.gpuUsage : -1
                            detail: !SystemStats.gpuAvailable ? "unavailable" : (SystemStats.gpuTempC >= 0 ? Math.round(SystemStats.gpuTempC) + "°C  " : "") + popup.gib(SystemStats.gpuMemUsedMb, SystemStats.gpuMemTotalMb)
                        }
                    }

                    ColumnLayout {
                        visible: popup.dashboardOptions.showVolume !== false
                            || popup.dashboardOptions.showBrightness !== false
                            || popup.dashboardOptions.showGamma !== false
                            || popup.dashboardOptions.showProfile !== false
                        Item { Layout.preferredHeight: 8 }
                        DashMeter {
                            visible: popup.dashboardOptions.showVolume !== false
                            label: "volume"
                            value: popup.audioReady ? popup.volumePct : -1
                            editable: popup.audioReady
                            accent: popup.audioMuted ? Theme.error : Theme.primary
                            action: popup.audioReady ? (popup.audioMuted ? "unmute" : "mute") : ""
                            detail: popup.audioReady ? "" : "no output"
                            onActivated: popup.toggleMute()
                            onEdited: pct => {
                                if (popup.audioReady)
                                    popup.sink.audio.volume = pct / 100;
                            }
                        }
                        DashMeter {
                            visible: popup.dashboardOptions.showBrightness !== false && Indicators.brightnessPercent >= 0
                            label: "display"
                            value: Indicators.brightnessPercent
                            editable: true
                            onEdited: value => Indicators.setBrightness(value)
                        }
                        DashMeter {
                            visible: popup.dashboardOptions.showGamma !== false
                            label: "gamma"
                            value: Theme.gammaEnabled ? Theme.gammaMaster : -1
                            editable: Theme.gammaEnabled
                            accent: Theme.gammaEnabled ? Theme.primary : Theme.outline
                            minimumValue: 0.5
                            maximumValue: 2.5
                            stepSize: 0.05
                            valueSuffix: "×"
                            action: Theme.gammaEnabled ? "[on]" : "[off]"
                            onEdited: value => GammaService.setValue("gammaMaster", value)
                            onActivated: GammaService.setEnabled(!Theme.gammaEnabled)
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            visible: popup.dashboardOptions.showProfile !== false && PowerProfiles.profile !== undefined
                            DashMono {
                                text: "profile"
                            }
                            Item {
                                Layout.fillWidth: true
                            }
                            DashCommand {
                                text: PowerProfiles.profile === PowerProfile.PowerSaver ? "power-saver ↻" : PowerProfiles.profile === PowerProfile.Performance ? "performance ↻" : "balanced ↻"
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
                    }

                    ColumnLayout {
                        visible: popup.dashboardOptions.showMedia !== false && popup.activePlayer !== null
                        Layout.fillWidth: true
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
                                    Behavior on opacity {
                                        NumberAnimation {
                                            duration: 150
                                        }
                                    }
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
                                    text: popup.activePlayer?.trackTitle || "unknown track"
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
                                    MediaButton {
                                        visible: MediaService.players.length > 1
                                        Layout.minimumWidth: 26
                                        font.pixelSize: Theme.px("dashboard", 12)
                                        Accessible.name: "Previous session"
                                        text: ""
                                        onTriggered: MediaService.cycle(-1)
                                    }
                                    DashMono {
                                        Layout.minimumWidth: 0
                                        Layout.maximumWidth: Theme.px("dashboard", 180)
                                        text: popup.activePlayer?.identity || "media"
                                        color: Theme.primary
                                    }
                                    MediaButton {
                                        visible: MediaService.players.length > 1
                                        Layout.minimumWidth: 26
                                        font.pixelSize: Theme.px("dashboard", 12)
                                        Accessible.name: "Next session"
                                        text: ""
                                        onTriggered: MediaService.cycle(1)
                                    }
                                    Item {
                                        Layout.fillWidth: true
                                    }
                                    MediaButton {
                                        Accessible.name: "Previous track"
                                        text: ""
                                        enabled: !!popup.activePlayer?.canGoPrevious
                                        onTriggered: MediaService.skip(-1)
                                    }
                                    MediaButton {
                                        Accessible.name: MediaService.isPlaying ? "Pause" : "Play"
                                        text: MediaService.isPlaying ? "" : ""
                                        enabled: !!popup.activePlayer?.canTogglePlaying
                                        onTriggered: MediaService.toggle()
                                    }
                                    MediaButton {
                                        Accessible.name: "Next track"
                                        text: ""
                                        enabled: !!popup.activePlayer?.canGoNext
                                        onTriggered: MediaService.skip(1)
                                    }
                                }
                            }
                        }
                    }
                    AudioVisualizer {
                        Layout.fillWidth: true
                        requested: popup.visible && popup.dashboardOptions.showVisualizer !== false
                            && (Spectrum.desktop || (popup.dashboardOptions.showMedia !== false && !!popup.activePlayer))
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        readonly property bool showLabels: popup.dashboardOptions.quickActionIconsOnly !== true
                        id: actions
                        visible: popup.dashboardOptions.showQuickActions !== false
                        DashboardAction {
                            visible: actions.enabledAction("dnd")
                            glyph: NotifService.dnd ? "" : ""
                            label: NotifService.dnd ? "dnd:on" : "dnd:off"
                            onTriggered: NotifService.toggleDnd()
                        }
                        Item { visible: actions.showLabels; Layout.fillWidth: true }
                        DashboardAction {
                            visible: actions.enabledAction("caffeine")
                            glyph: ""
                            label: PowerService.caffeine ? "caffeine:on" : "caffeine"
                            color: PowerService.caffeine ? Theme.primary : Theme.textOnSurfaceVariant
                            onTriggered: PowerService.caffeine = !PowerService.caffeine
                        }
                        Item { visible: actions.showLabels; Layout.fillWidth: true }
                        DashboardAction {
                            visible: actions.enabledAction("recorder")
                            glyph: Recorder.busy ? Recorder.icon : ""
                            label: ""
                            color: Recorder.busy ? Theme.error : Theme.primary
                            Layout.minimumWidth: iconsOnly ? 32 : 24
                            onTriggered: popup.openRecorderRequested()
                        }
                        Item { visible: actions.showLabels; Layout.fillWidth: true }
                        DashboardAction {
                            visible: actions.enabledAction("settings")
                            glyph: ""
                            label: "settings"
                            onTriggered: popup.openSettingsRequested()
                        }
                        Item { visible: actions.showLabels; Layout.fillWidth: true }
                        DashboardAction {
                            visible: actions.enabledAction("lock")
                            glyph: ""
                            label: "lock"
                            onTriggered: popup.lockRequested()
                        }
                        Item { visible: actions.showLabels; Layout.fillWidth: true }
                        DashboardAction {
                            visible: actions.enabledAction("power")
                            glyph: ""
                            label: "power"
                            onTriggered: popup.openPowerRequested()
                        }
                        function enabledAction(id) { return popup.dashboardOptions.quickActions?.[id] !== false }
                    }
                }
            }
        }
    }

    function gib(used: real, total: real): string {
        return (used / 1024).toFixed(1) + "/" + (total / 1024).toFixed(1) + " GiB";
    }

    function toggleMute(): void {
        if (audioReady)
            sink.audio.muted = !sink.audio.muted;
    }

}
