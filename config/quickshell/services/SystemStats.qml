pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Lightweight system telemetry shared by the bar modules and dashboard.
Singleton {
    id: root

    property real cpuUsage: 0
    property int logicalCpus: 0
    property real ramPercent: 0
    property real ramUsedMb: 0
    property real ramTotalMb: 0

    property bool gpuAvailable: false
    property real gpuUsage: 0
    property real gpuMemUsedMb: 0
    property real gpuMemTotalMb: 0
    property real gpuTempC: -1
    property string gpuName: ""

    property int dashboards: 0
    readonly property bool locker: !!Quickshell.env("QS_LOCK_ACTION")
    readonly property bool cpuRequested: locker ? Theme.layout.lockStats !== 1 :
        dashboards > 0 || Theme.barModules.some(m => m.enabled && m.id === "cpu")
    readonly property bool memoryRequested: locker ? Theme.layout.lockStats !== 1 :
        dashboards > 0 || Theme.barModules.some(m => m.enabled && m.id === "ram")
    readonly property bool gpuRequested: !locker && (dashboards > 0 ||
        Theme.barModules.some(m => m.enabled && m.id === "gpu"))

    onDashboardsChanged: {
        if (dashboards === 1) {
            cpu.reload();
            memory.reload();
        }
    }

    property real prevCpuTotal: -1
    property real prevCpuIdle: 0

    function updateCpu(textData: string): void {
        const line = textData.slice(0, textData.indexOf("\n"));
        if (!line.startsWith("cpu ")) return;
        if (!logicalCpus) logicalCpus = (textData.match(/^cpu[0-9]+ /gm) || []).length;
        const p = line.trim().split(/\s+/);
        let total = 0;
        for (let i = 1; i < p.length && i <= 8; i++) total += Number(p[i]) || 0;
        const idle = (Number(p[4]) || 0) + (Number(p[5]) || 0);
        if (prevCpuTotal >= 0) {
            const dTotal = total - prevCpuTotal;
            const dIdle = idle - prevCpuIdle;
            if (dTotal > 0) {
                root.cpuUsage = Math.max(0, Math.min(100, (1 - dIdle / dTotal) * 100));
            }
        }
        prevCpuTotal = total;
        prevCpuIdle = idle;
    }

    function updateMemory(textData: string): void {
        let totalKb = 0;
        let availKb = 0;
        const lines = textData.split("\n");
        for (let i = 0; i < lines.length; i++) {
            const l = lines[i];
            if (l.indexOf("MemTotal:") === 0) totalKb = parseInt(l.replace(/[^0-9]/g, ""), 10) || 0;
            else if (l.indexOf("MemAvailable:") === 0) availKb = parseInt(l.replace(/[^0-9]/g, ""), 10) || 0;
            if (totalKb > 0 && availKb > 0) break;
        }
        if (totalKb > 0) {
            const usedKb = Math.max(0, totalKb - availKb);
            root.ramUsedMb = usedKb / 1024.0;
            root.ramTotalMb = totalKb / 1024.0;
            root.ramPercent = Math.max(0, Math.min(100, (usedKb / totalKb) * 100));
        }
    }

    function updateGpu(textData: string): void {
        const line = textData.split("\n")[0].trim();
        if (!line) return;
        const p = line.split(",");
        if (p.length < 5) return;
        const usage = parseFloat(p[0]);
        const used = parseFloat(p[1]);
        const total = parseFloat(p[2]);
        const temp = parseFloat(p[3]);
        if (!isNaN(usage)) root.gpuUsage = Math.max(0, Math.min(100, usage));
        if (!isNaN(used)) root.gpuMemUsedMb = used;
        if (!isNaN(total)) root.gpuMemTotalMb = total;
        if (!isNaN(temp)) root.gpuTempC = temp;
        root.gpuName = p.slice(4).join(",").trim();
        root.gpuAvailable = true;
    }

    FileView {
        id: cpu
        path: "/proc/stat"
        onLoaded: root.updateCpu(text())
    }

    FileView {
        id: memory
        path: "/proc/meminfo"
        onLoaded: root.updateMemory(text())
    }

    Process {
        id: gpuProc
        command: ["nvidia-smi", "--query-gpu=utilization.gpu,memory.used,memory.total,temperature.gpu,name", "--format=csv,noheader,nounits"]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: root.updateGpu(text)
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) root.gpuAvailable = false;
        }
    }

    Timer {
        interval: 2000
        repeat: true
        running: root.cpuRequested || root.memoryRequested
        onTriggered: {
            if (root.cpuRequested) cpu.reload();
            if (root.memoryRequested) memory.reload();
        }
    }

    Timer {
        interval: 3000
        repeat: true
        running: root.gpuRequested
        triggeredOnStart: true
        onTriggered: if (!gpuProc.running) gpuProc.running = true
    }
}
