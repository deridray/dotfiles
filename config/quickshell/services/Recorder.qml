pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "RecorderArgs.js" as Args

Singleton {
    id: rec

    readonly property var options: Theme.overrideFor("recorder")
    readonly property var sources: ["screen", "region", "portal", "audio only", "custom"].concat(Quickshell.screens.map(s => s.name))
    readonly property var rates: [30, 60, 90, 120, 144, 240]
    readonly property var codecs: ["auto", "h264", "hevc", "av1", "vp8", "vp9", "hevc_hdr", "av1_hdr", "hevc_10bit", "av1_10bit", "h264_vulkan", "hevc_vulkan", "hevc_10bit_vulkan", "av1_vulkan", "av1_hdr_vulkan", "av1_10bit_vulkan"]
    readonly property var qualities: ["medium", "high", "very_high", "ultra"]
    readonly property var durations: [15, 30, 60, 120, 300]
    readonly property var formats: ["mkv", "mp4", "webm", "flv"]
    readonly property string source: options.source || "screen"
    readonly property string folder: expand(options.directory || "~/videos/recordings")
    readonly property string replayFolder: options.separateFolders ? expand(options.replayDirectory || "~/videos/replays") : folder
    function expand(path) {
        const home = Quickshell.env("HOME");
        return path === "~" ? home : path.startsWith("/") ? path : home + "/" + path.replace(/^~\//, "");
    }

    property string phase: "idle"
    property var session: ({})
    property string mode: "record"
    readonly property bool replay: mode === "replay"
    readonly property bool streaming: mode === "stream"
    readonly property bool screenshot: mode === "screenshot"
    property bool extraRecording: false
    property bool performance: false
    property bool overlay: false
    property bool fpsVisible: false
    property int updateFps: -1
    function toggleOverlay(fps) {
        if (fps) fpsVisible = !fpsVisible;
        else overlay = !overlay;
        if (!active) notify((fps ? "Capture FPS" : "Recording overlay") + ((fps ? fpsVisible : overlay) ? " enabled for capture" : " disabled"));
        else if (fps && fpsVisible && session.quiet) notify("Enable GSR logs to see capture FPS");
    }
    function readStats(line) {
        const match = /update fps: (\d+)/.exec(line);
        if (match) updateFps = Number(match[1]);
    }
    property string recordingDirectory
    // Stream credentials must never go in appearance.json.
    property string streamUrl: ""
    property string streamAuth: ""
    property bool paused: false
    property bool stopRequested: false
    property bool fullReplay: false
    property string socketPath
    property string file
    property string directory
    property string lastError
    property string request
    property double startedAt
    property double pausedAt
    property int seconds: 0
    property int bufferSeconds: 0
    readonly property bool busy: phase !== "idle"
    readonly property bool active: phase === "running"
    readonly property string elapsed: {
        const n = replay ? Math.min(seconds, bufferSeconds) : seconds;
        return (n >= 3600 ? Math.floor(n/3600) + ":" : "") +
            String(Math.floor(n/60) % 60).padStart(2,"0") + ":" + String(n % 60).padStart(2,"0");
    }
    readonly property string state: active ? (streaming ? extraRecording ? "live + rec" : "live" : replay ? extraRecording ? "replay + rec" : "replay" : paused ? "paused" : "recording") : phase
    readonly property string icon: streaming ? "" : extraRecording ? "" : replay ? "󰑓" : paused ? "" : ""

    function notify(message) {
        Quickshell.execDetached(["notify-send", "-a", "QuickShell", "Screen recorder", message]);
    }
    function fail(message) {
        phase = "idle";
        lastError = message;
        notify(message);
    }
    function openFolder(path) {
        if (folderAction.running) return;
        folderAction.path = path || (busy ? directory : folder);
        folderAction.exec(["mkdir", "-p", "--", folderAction.path]);
    }
    Process {
        id: folderAction
        property string path
        onExited: code => {
            if (code) rec.notify("Cannot create " + path);
            else Quickshell.execDetached(["xdg-open", path]);
        }
    }
    function start(asReplay: bool): void { begin(asReplay ? "replay" : "record"); }
    function begin(kind: string): void {
        if (busy || prepare.running || command.running) return;
        if (!Quickshell.env("XDG_RUNTIME_DIR")) { fail("No Wayland runtime directory"); return; }
        if (!sources.includes(source)) { fail("Selected display is disconnected. Choose a source in Settings."); return; }
        if (kind === "stream" && !/^(rtmps?|https?|srt|udp):\/\/\S+$/i.test(streamUrl)) {
            fail("Enter a stream URL in Recorder → Advanced"); return;
        }
        session = Object.assign({}, options, {source: source});
        mode = kind;
        extraRecording = false;
        paused = false;
        stopRequested = false;
        lastError = "";
        seconds = 0;
        updateFps = -1;
        recordingDirectory = folder;
        directory = replay ? replayFolder : folder;
        phase = "starting";
        delay.restart();
    }
    Timer {
        id: delay
        interval: Math.max(420, Theme.animationMs(260, "powerMenu") + 120)
        onTriggered: prepare.exec(["mkdir", "-p", "--", rec.directory, rec.recordingDirectory])
    }
    Process {
        id: prepare
        onExited: code => {
            if (rec.phase !== "starting") return;
            if (code) { rec.fail("Cannot create " + rec.directory); return; }
            if (rec.session.source === "region" && !rec.session.region) {
                rec.phase = "selecting";
                selectArea.exec(["slurp", "-f", "%wx%h+%x+%y"]);
            } else rec.launch("");
        }
    }
    Process {
        id: selectArea
        stdout: StdioCollector {}
        onExited: code => {
            const box = stdout.text.trim();
            if (code || !/^[1-9]\d*x[1-9]\d*\+-?\d+\+-?\d+$/.test(box)) rec.phase = "idle";
            else rec.launch(box);
        }
    }

    function launch(box) {
        const stamp = Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss-zzz");
        const format = screenshot ? "jpg" : session.source === "audio only" ? "mp3"
            : streaming ? (["flv","mpegts","whip"][session.streamFormat] || "flv") : formats[session.format] || "mkv";
        socketPath = Quickshell.env("XDG_RUNTIME_DIR") + "/qs-gsr-" + stamp + ".sock";
        file = directory + "/" + (screenshot ? "Screenshot_" : "Recording_") + stamp + "." + format;
        let args;
        try {
            bufferSeconds = replay ? Args.number(session.bufferSeconds, durations[session.duration] || 60, 2, 86400, "Replay seconds") : 0;
            args = Args.build(session, {
                mode, format, box, file, socket: socketPath, url: streamUrl,
                seconds: bufferSeconds, recordDir: recordingDirectory, replayDir: directory,
                fps: rates[session.rate] || 60, codec: codecs[session.codec] || "auto",
                quality: qualities[session.quality] || "very_high"
            });
        } catch (e) { fail(e.message); return; }
        engine.environment = streaming && streamAuth ? {GSR_AUTH: streamAuth} : {};
        phase = "starting";
        engine.exec(args);
    }
    Process {
        id: engine
        stdout: SplitParser { onRead: line => rec.readStats(line) }
        stderr: SplitParser {
            onRead: line => {
                rec.readStats(line);
                if (!rec.streaming && /error|failed|denied|not supported|invalid/i.test(line))
                    rec.lastError = line.trim().slice(0,240);
            }
        }
        onStarted: {
            if (rec.screenshot) { rec.phase = "saving"; return; }
            rec.phase = "connecting";
            probe.restart();
        }
        onExited: code => {
            probe.stop();
            rec.extraRecording = false;
            if (rec.streaming) {
                engine.environment = {};
                engine.command = [];
            }
            if (rec.phase === "canceling") { rec.phase = "idle"; return; }
            const stopping = rec.phase === "stopping";
            if ((!stopping && !rec.screenshot) || code !== 0) {
                rec.fail(rec.lastError || "Recording ended unexpectedly. Check the source and encoder.");
            } else if (rec.replay || rec.streaming) {
                rec.phase = "idle";
            } else {
                rec.phase = "saving";
                verify.exec(["test", "-s", rec.file]);
            }
        }
    }
    // A portal chooser can stay open for a while. Start the clock only when
    // the recorder is listening, and never poll while recording or idle.
    Timer {
        id: probe
        interval: 200
        onTriggered: if (engine.running) statusCheck.exec(["gsr-cli", "-ipc", rec.socketPath, "status"])
    }
    Process {
        id: statusCheck
        onExited: code => {
            if (rec.phase !== "connecting" || !engine.running) return;
            if (code) { probe.restart(); return; }
            rec.startedAt = Date.now();
            rec.phase = "running";
        }
    }
    Process {
        id: verify
        onExited: code => {
            if (code) rec.fail("No file was saved. Check the recording folder.");
            else {
                rec.phase = "idle";
                rec.notify("Saved " + rec.file);
            }
        }
    }
    Timer {
        running: rec.active && !rec.paused && (!rec.replay || rec.seconds < rec.bufferSeconds)
        interval: 1000
        repeat: true
        onTriggered: rec.seconds = Math.floor((Date.now() - rec.startedAt) / 1000)
    }
    function stop(): void {
        if (phase === "starting") { delay.stop(); phase = "idle"; return; }
        if (phase === "connecting") {
            probe.stop();
            phase = "canceling";
            engine.signal(2);
            return;
        }
        if (phase === "selecting") { selectArea.running = false; return; }
        if (!active) return;
        if (command.running) { stopRequested = true; return; }
        phase = "stopping";
        engine.signal(2); // SIGINT finalizes this instance's file.
    }
    Component.onDestruction: { if (engine.running) engine.signal(2); }

    readonly property bool micEnabled: (options.audio ?? 0) >= 4
        ? !!options.addMic : options.audio === 2 || options.audio === 3

    function toggleMic(): void {
        const mode = options.audio ?? 0;
        const enabled = !micEnabled;
        if (mode >= 4) Theme.setOverride("recorder","addMic",enabled);
        else Theme.setOverride("recorder","audio",[3,2,1,0][mode]);
        notify("Microphone " + (enabled ? "on" : "off") + (busy ? " for the next session" : ""));
    }
    function toggleCamera(): void {
        Theme.setOverride("recorder","camera",!options.camera);
        notify("Camera overlay " + (options.camera ? "on" : "off") + (busy ? " for the next session" : ""));
    }

    function toggleRecording(): void {
        if (active && (replay || streaming)) toggleExtra();
        else if (!busy) start(false);
        else if (!replay && !streaming) stop();
    }
    function toggleReplay(): void {
        if (!busy) start(true);
        else if (replay) stop();
    }
    function pause(): void {
        if (active && (streaming || replay)) { notify("Pause is available for regular recordings only"); return; }
        if (active && !streaming && !replay && !command.running) {
            request = paused ? "resume" : "pause";
            command.exec(["gsr-cli", "-ipc", socketPath, "set-paused", String(!paused)]);
        }
    }
    function toggleExtra(): void {
        if (!active || !(replay || streaming) || command.running) return;
        request = extraRecording ? "finish" : "capture";
        command.exec(["gsr-cli", "-ipc", socketPath, extraRecording ? "stop-replay-recording" : "start-replay-recording"]);
    }
    function saveReplay(): void { saveClip(0); }
    function saveClip(length: int): void {
        if (!active || !replay) { notify("Start the replay buffer before saving a clip"); return; }
        if (active && replay && !command.running) {
            request = "save";
            fullReplay = length <= 0 || length >= bufferSeconds;
            const args = ["gsr-cli", "-ipc", socketPath, "save-replay"];
            if (length > 0) args.push(String(Math.min(bufferSeconds,length)));
            command.exec(args);
        }
    }
    Process {
        id: command
        stdout: StdioCollector {}
        onExited: code => {
            if (!rec.active) return;
            if (rec.stopRequested) Qt.callLater(rec.stop);
            if (code) { rec.notify("Could not " + rec.request + ". Check that capture has started."); return; }
            if (rec.request === "save") {
                if (rec.session.restart && rec.fullReplay) { rec.startedAt = Date.now(); rec.seconds = 0; }
                rec.notify("Replay saved " + stdout.text.trim());
            } else if (rec.request === "capture" || rec.request === "finish") {
                rec.extraRecording = rec.request === "capture";
                if (!rec.extraRecording) rec.notify("Saved " + stdout.text.trim());
            } else {
                rec.paused = rec.request === "pause";
                if (rec.paused) rec.pausedAt = Date.now();
                else rec.startedAt += Date.now() - rec.pausedAt;
            }
        }
    }
}
