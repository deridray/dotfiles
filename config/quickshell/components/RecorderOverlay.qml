import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"

// Non-interactive status display. GSR reports capture updates, not game FPS.
PanelWindow {
    id: hud
    anchors {top:true; right:true}
    margins { top: Theme.bottomBar ? 10 : Theme.barHeight + 10; right: 10 }
    color:"transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell-recorder-status"
    WlrLayershell.layer: WlrLayer.Overlay
    mask: Region {}
    visible: Recorder.performance || (Recorder.active && (Recorder.overlay || Recorder.fpsVisible))
    implicitWidth: Math.max(1, info.implicitWidth + 26)
    implicitHeight: Math.max(1, info.implicitHeight + 16)
    onVisibleChanged: updateStats()
    property bool tracking: false
    function updateStats() {
        const requested = visible && Recorder.performance;
        if (tracking === requested) return;
        tracking = requested;
        SystemStats.dashboards += tracking ? 1 : -1;
    }
    Connections {
        target: Recorder
        function onPerformanceChanged() { Qt.callLater(hud.updateStats); }
    }
    Component.onDestruction: if (tracking) SystemStats.dashboards--
    Rectangle {
        anchors.fill:parent
        radius:Theme.radiusFor("powerMenu")
        color:Theme.backgroundFor("powerMenu",Theme.surface)
        border.color:Theme.outlineVariant
        Column {
            id:info
            anchors.centerIn:parent
            spacing:4
            DashMono {
                section:"powerMenu"
                visible:Recorder.overlay && Recorder.active
                text:Recorder.state+"  "+Recorder.elapsed
                color:Theme.primary
            }
            DashMono {
                section:"powerMenu"
                visible:Recorder.fpsVisible && Recorder.active
                text:"capture  "+(Recorder.updateFps < 0 ? "—" : Recorder.updateFps)+" fps"
            }
            DashMono {
                section:"powerMenu"
                visible:Recorder.performance
                text:"cpu "+Math.round(SystemStats.cpuUsage)+"%  ram "+Math.round(SystemStats.ramPercent)+"%"
                    +(SystemStats.gpuAvailable ? "  gpu "+Math.round(SystemStats.gpuUsage)+"%" : "")
            }
        }
    }
}
