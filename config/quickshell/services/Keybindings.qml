pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    readonly property string ipc: "$HOME/.local/bin/quickshell ipc call "
    // Each local action belongs to one focused page. Only desktop actions go to Mango.
    readonly property var groups: ({
        Desktop: {launcher:"launcher toggle", emoji:"launcher openMode emoji", clipboard:"clipboard toggle",
            wallpaper:"wallpaper toggle", dashboard:"dashboard toggle", controls:"control toggle",
            notifications:"notifications togglePanel", settings:"settings toggle", power:"power toggle",
            captureOverlay:"recorder overlay", captureFps:"recorder fps", performance:"recorder performance",
            recorder:"recorder toggle", recorderScreenshot:"screenshot shadowplay",
            broadcast:"recorder stream", recorderMic:"recorder microphone", recorderCamera:"recorder camera",
            record:"recorder record", pauseRecording:"recorder pause",
            replayBuffer:"recorder replay", saveReplay:"recorder saveReplay", stopRecording:"recorder stop",
            screenshot:"screenshot toggle", fullscreen:"screenshot fullscreen", lock:"$HOME/.config/quickshell/session-action.sh lock"},
        Launcher: {close:"Escape", previous:"Up", next:"Down", activate:"Return", pin:"Ctrl+P", emoji:"Ctrl+E", nextTab:"Tab", previousTab:"Shift+Tab"},
        Clipboard: {close:"Escape", previous:"Up", next:"Down", copy:"Return", pin:"Ctrl+P", clearHistory:"Ctrl+Shift+BackSpace"},
        Dashboard: {recorder:"", close:"Escape", mute:"M", dnd:"D", settings:"S", playPause:"Space", previousTrack:"", nextTrack:"", previousSession:"", nextSession:"", caffeine:"", lock:"", power:""},
        Controls: {close:"Escape", network:"", bluetooth:"", audio:"", power:""},
        Notifications: {close:"Escape", dnd:"", clearAll:""},
        Wallpaper: {close:"Escape", left:"Left", right:"Right", up:"Up", down:"Down", apply:"Return"},
        Recorder: {back:"Escape", next:"Right", previous:"Left", down:"Down", up:"Up", nextTab:"Tab", previousTab:"Shift+Tab", select:"Return", confirm:"Space"},
        Power: {back:"Escape", next:"Right", previous:"Left", down:"Down", up:"Up", nextTab:"Tab", previousTab:"Shift+Tab", select:"Return", confirm:"Space"},
        Screenshot: {close:"Escape", switchMode:"Tab", area:"1", window:"2"},
        Settings: {close:"Escape"},
        Tray: {close:"Escape", back:"Left"}
    })
    readonly property var recorderActions: ({
        recorder:"Open recorder", record:"Start / stop recording", pauseRecording:"Pause / resume recording",
        replayBuffer:"Toggle instant replay", saveReplay:"Save replay", stopRecording:"Stop current session",
        recorderScreenshot:"Fullscreen screenshot", broadcast:"Start / stop broadcast",
        recorderMic:"Microphone for next session", recorderCamera:"Camera for next session",
        captureOverlay:"Recording status overlay", captureFps:"Capture FPS", performance:"Performance overlay"
    })
    readonly property var names: ["Escape","Return","Tab","BackSpace","Delete","Insert","Home","End","Page_Up","Page_Down","Up","Down","Left","Right","Space","Print","Period","Comma","Minus","Equal","Slash","Semicolon","BracketLeft","BracketRight","Grave"]
    readonly property var codes: [Qt.Key_Escape,Qt.Key_Return,Qt.Key_Tab,Qt.Key_Backspace,Qt.Key_Delete,Qt.Key_Insert,Qt.Key_Home,Qt.Key_End,Qt.Key_PageUp,Qt.Key_PageDown,Qt.Key_Up,Qt.Key_Down,Qt.Key_Left,Qt.Key_Right,Qt.Key_Space,Qt.Key_Print,Qt.Key_Period,Qt.Key_Comma,Qt.Key_Minus,Qt.Key_Equal,Qt.Key_Slash,Qt.Key_Semicolon,Qt.Key_BracketLeft,Qt.Key_BracketRight,Qt.Key_QuoteLeft]
    readonly property var mods: ["Super","Ctrl","Alt","Shift"]
    property string error: ""
    property string source: ""
    property bool saving: false

    function normalize(value) {
        const parts = value.toLowerCase().replace(/\s/g,"").split("+");
        let key = parts.pop();
        key = ({esc:"escape",enter:"return",pageup:"page_up",pagedown:"page_down",".":"period",",":"comma"})[key] ?? key;
        const name = names.find(n => n.toLowerCase() === key) ?? (/^([a-z0-9]|f([1-9]|1[0-9]|2[0-4]))$/.test(key) ? key.toUpperCase() : "");
        const prefix = mods.filter(m => parts.includes(m.toLowerCase()));
        return name && prefix.length === parts.length ? prefix.concat(name).join("+") : "";
    }

    function action(group, event) {
        const k = event.key;
        let key = k === Qt.Key_Enter ? "Return" : k === Qt.Key_Backtab ? "Tab" : names[codes.indexOf(k)];
        if (!key && k >= Qt.Key_F1 && k <= Qt.Key_F24) key = "F" + (k - Qt.Key_F1 + 1);
        if (!key && ((k >= 65 && k <= 90) || (k >= 48 && k <= 57))) key = String.fromCharCode(k);
        if (!key) return "";
        const m = event.modifiers;
        const chord = (m & Qt.MetaModifier ? "Super+" : "") + (m & Qt.ControlModifier ? "Ctrl+" : "")
            + (m & Qt.AltModifier ? "Alt+" : "") + ((m & Qt.ShiftModifier) || k === Qt.Key_Backtab ? "Shift+" : "") + key;
        const id = Object.keys(groups[group]).find(a => binding(group,a) === chord);
        if (!id) return "";
        event.accepted = true;
        if (event.isAutoRepeat && !["previous","next","left","right","up","down"].includes(id)) return "";
        return id;
    }

    function command(id) {
        const value = groups.Desktop[id];
        return id === "lock" ? value : ipc + value;
    }
    function parse(line) {
        const m = /^(\s*bind\s*=\s*)([^,]+),([^,]+),(.*)$/.exec(line);
        if (!m) return null;
        const prefix = m[2].trim().toUpperCase() === "NONE" ? "" : m[2]+"+";
        return {prefix:m[1], chord:normalize(prefix+m[3]), tail:m[4],
            cmd:m[4].replace(/\s+#.*$/,"").trim()};
    }
    function binding(group,id) {
        if (group !== "Desktop") return Theme.shortcuts[group+"."+id] ?? groups[group][id];
        const target = "spawn," + command(id);
        for (const line of source.split("\n")) {
            const row = parse(line);
            if (row?.cmd === target) return row.chord;
        }
        return "";
    }
    function assign(group,id,value) {
        error = "";
        const chord = normalize(value);
        if (value.trim() && !chord) return fail("Use a key name such as Ctrl+Shift+Backspace");
        if (chord && Object.keys(groups[group]).some(other => other !== id && binding(group,other) === chord))
            return fail("Already assigned in " + group);
        if (group !== "Desktop") {
            if (chord && ["Launcher","Clipboard","Wallpaper"].includes(group) && /^[A-Z0-9]$/.test(chord))
                return fail("Add a modifier to keep search available");
            const next = Object.assign({},Theme.shortcuts);
            next[group+"."+id] = chord;
            Theme.shortcuts = next;
            Theme.saveAppearance();
            return true;
        }
        if (!binds.loaded || saving || !source) return fail("Mango bindings are not ready");
        const keys = chord.split("+");
        let key = keys.pop();
        if (chord && !keys.length && !/^(F\d+|Print)$/.test(key)) return fail("Use a modifier for desktop shortcuts");
        if (/^[A-Z]$/.test(key) || names.indexOf(key) >= names.indexOf("Space") && key !== "Print") key = key.toLowerCase();
        const pair = (keys.join("+").toUpperCase() || "NONE") + "," + key;
        const lines = source.split("\n");
        const target = "spawn,"+command(id);
        let index = -1;
        for (let i=0; i<lines.length; ++i) {
            const row = parse(lines[i]);
            if (!row) continue;
            if (row.cmd === target) {
                if (index >= 0) return fail("Duplicate commands in binds.toml");
                index = i;
            } else if (chord && row.chord === chord) return fail("Already used in binds.toml");
        }
        if (index >= 0) {
            const row = parse(lines[index]);
            if (chord) lines[index] = row.prefix + pair + "," + row.tail;
            else lines.splice(index,1);
        } else if (chord) lines.splice(lines.at(-1) === "" ? lines.length-1 : lines.length,0,"bind="+pair+","+target);
        const updated = lines.join("\n");
        if (updated !== source) {
            source = updated;
            saving = true;
            binds.setText(updated);
        }
        return true;
    }
    function fail(message) { error = message; return false; }
    FileView {
        id: binds
        path: MangoConfig.directory + "binds.toml"
        watchChanges: true
        onFileChanged: if (!root.saving) reload()
        onLoaded: root.source = text()
        onSaved: { root.saving = false; reload(); }
        onSaveFailed: { root.source = ""; root.saving = false; root.fail("Could not save binds.toml"); reload(); }
        onLoadFailed: root.fail("Could not read binds.toml")
    }
}
