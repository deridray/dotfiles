import QtQuick
import "../services"
import "." as Panels

Panels.ActionMenu {
    signal settingsRequested()
    shortcutGroup: "Recorder"
    layerName: "quickshell-recorder"
    headerId: "recorder"
    // Freeze the row while it slides away so record never morphs into cancel.
    actions: availableActions
    headingText: statusText
    readonly property string statusText: !Recorder.busy ? "screen recorder"
        : Recorder.state + (Recorder.active ? "  " + Recorder.elapsed : "")
    onOpenChanged: {
        if (open) {
            actions = Qt.binding(() => availableActions);
            headingText = Qt.binding(() => statusText);
        } else {
            actions = availableActions;
            headingText = statusText;
        }
    }
    readonly property var availableActions: {
        const items = [];
        if (!Recorder.busy) {
            items.push({key:"record", label:"record", icon:""});
            if (Recorder.source !== "audio only") {
                items.push({key:"replay", label:"replay", icon:"󰑓"});
                if (Recorder.options.showShot) items.push({key:"shot", label:"screenshot", icon:""});
                if (Recorder.streamUrl) items.push({key:"stream", label:"go live", icon:"", confirm:true});
            }
        } else {
            if (Recorder.active) {
                if (Recorder.replay) items.push({key:"save", label:"save clip", icon:""});
                if (Recorder.replay && Number(Recorder.session.clipSeconds) > 0)
                    items.push({key:"clip", label:Math.min(Recorder.bufferSeconds, Number(Recorder.session.clipSeconds)) + " s", icon:""});
                if (Recorder.replay || Recorder.streaming)
                    items.push({key:"extra", label:Recorder.extraRecording ? "end rec" : "record", icon:""});
                else items.push({key:"pause", label:Recorder.paused ? "resume" : "pause", icon:Recorder.paused ? "" : ""});
            }
            if (["starting","selecting","connecting","running"].includes(Recorder.phase))
                items.push({key:"stop", label:Recorder.active ? "stop" : "cancel", icon:""});
        }
        items.push({key:"mic", keepOpen:true, icon:Recorder.micEnabled ? "" : "",
            label:(Recorder.busy ? "next mic " : "mic ") + (Recorder.micEnabled ? "on" : "off")});
        items.push({key:"folder", label:Recorder.options.separateFolders ? "videos" : "folder", icon:""});
        if (Recorder.options.separateFolders)
            items.push({key:"clips", label:"clips", icon:""});
        items.push({key:"settings", label:"settings", icon:""});
        return items;
    }
    onActivated: key => {
        switch (key) {
        case "record": Recorder.start(false); break;
        case "replay": Recorder.start(true); break;
        case "pause": Recorder.pause(); break;
        case "stop": Recorder.stop(); break;
        case "save": Recorder.saveReplay(); break;
        case "mic": Recorder.toggleMic(); break;
        case "folder": Recorder.openFolder(Recorder.folder); break;
        case "clips": Recorder.openFolder(Recorder.replayFolder); break;
        case "clip": Recorder.saveClip(Number(Recorder.session.clipSeconds)); break;
        case "extra": Recorder.toggleExtra(); break;
        case "stream": Recorder.begin("stream"); break;
        case "shot": Recorder.begin("screenshot"); break;
        case "settings": settingsRequested(); break;
        }
    }
}
