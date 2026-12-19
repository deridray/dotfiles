import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../services"
import "../components"

ColumnLayout {
    id: page
    required property string tab
    readonly property var prefs: Recorder.options
    spacing: 10


    DashMono {
        section:"settings"; Layout.fillWidth:true
        visible:Recorder.busy
        text:"Changes apply to the next session."
        color:Theme.primary
    }
    Loader {
        Layout.fillWidth:true
        sourceComponent: ({capture:capture, audio:audioPage, video:video, replay:replay, files:files, advanced:advanced})[page.tab]
    }
    Component {
        id: capture
        ColumnLayout {
            spacing:10
            SettingsSection { title:"Capture source"; subtitle:"Screen uses the first monitor. Portal opens the system picker." }
            RecorderOptions { key:"source"; values:Recorder.sources }
            RecorderField { visible:Recorder.source === "region"; key:"region"; label:"Fixed area"; hint:"800x600+100+50 or blank to select" }
            RecorderField { visible:Recorder.source === "custom"; key:"customSource"; label:"GSR source"; hint:"screen|/dev/video0;width=25%;height=25%" }
            RecorderSwitch { visible:Recorder.source === "portal"; key:"restorePortal"; label:"Restore portal selection" }
            RecorderField { visible:Recorder.source === "portal"; key:"portalToken"; label:"Portal token file"; hint:"GSR default" }
            ColumnLayout {
                visible: Recorder.source !== "audio only"
                Layout.fillWidth:true
                spacing:10
                RecorderSwitch { key:"camera"; label:"Camera overlay" }
                RecorderField { visible:!!page.prefs.camera; key:"cameraSource"; label:"Camera source"; fallback:"/dev/video0;width=25%;height=25%;halign=end;valign=end" }
                RecorderSwitch { key:"cursor"; label:"Include cursor"; fallback:true }
                SettingsSection { title:"Framing and motion" }
                RecorderPick { key:"rate"; label:"FPS"; values:Recorder.rates.map(String); fallback:1; visible:!page.prefs.fps }
                RecorderField { key:"fps"; label:"Custom FPS"; hint:"Blank uses the preset" }
                RecorderPick { key:"frameMode"; label:"Frame timing"; values:["variable","constant","content"] }
                RecorderField { key:"resolution"; label:"Size limit"; hint:"1920x1080 or blank for original" }
            }
            SettingsSection { title:"Recorder menu"; subtitle:"Uses the power menu’s position and button layout." }
            RecorderSwitch { key:"showHeader"; label:"Show header"; fallback:true }
            RecorderSwitch { key:"alwaysShow"; label:"Show bar module when idle" }
            RecorderSwitch { key:"showShot"; label:"Add GSR screenshot button" }
        }
    }
    Component {
        id: audioPage
        ColumnLayout {
            spacing:10
            SettingsSection { title:"Audio source" }
            RecorderOptions { key:"audio"; values:["desktop","silent","mic","both","only apps","except apps","devices"] }
            Loader {
                Layout.fillWidth:true
                active:page.prefs.audio >= 4
                visible:active
                sourceComponent: Component { RecorderSources {} }
            }
            RecorderSwitch { visible:page.prefs.audio >= 4; key:"addMic"; label:"Include default microphone" }
            ColumnLayout {
                Layout.fillWidth:true
                visible: page.prefs.audio !== 1
                spacing:10
                SettingsSection { title:"Audio tracks" }
                RecorderSwitch { key:"split"; label:"Separate track for each source" }
                RecorderPick { key:"audioCodec"; label:"Codec"; values:["auto","opus","aac","mp3"]; visible: Recorder.source !== "audio only" }
                RecorderField { key:"audioBitrate"; label:"Bitrate (kbps)"; hint:"Automatic" }
            }
        }
    }
    Component {
        id: video
        ColumnLayout {
            spacing:10
            SettingsSection { title:"Encoding"; subtitle:"Codec support depends on the GPU. Vulkan encoders are experimental." }
            RecorderOptions { key:"codec"; values:Recorder.codecs }
            RecorderSwitch { key:"cpu"; label:"Use CPU encoding (H.264)" }
            RecorderSwitch { key:"fallback"; visible:!page.prefs.cpu; label:"Fall back to CPU if GPU encoding fails" }
            RecorderPick { key:"bitrateMode"; label:"Rate control"; values:["auto","qp","vbr","cbr"] }
            RecorderPick { key:"quality"; label:"Quality"; values:["medium","high","very high","ultra"]; fallback:2; visible:page.prefs.bitrateMode !== 3 }
            RecorderField { key:"bitrate"; label:"CBR (kbps)"; hint:"Replay and stream use CBR by default" }
            RecorderField { key:"keyint"; label:"Keyframes (s)"; hint:"2" }
            SettingsSection { title:"Color and performance" }
            RecorderSwitch { key:"fullRange"; label:"Full color range" }
            RecorderSwitch { key:"yuv444"; label:"Full chroma resolution (YUV 4:4:4)" }
            RecorderSwitch { key:"tune"; label:"Prefer quality over performance (NVIDIA)" }
            RecorderSwitch { key:"lowPower"; label:"Low power mode (AMD)" }
        }
    }
    Component {
        id: replay
        ColumnLayout {
            spacing:10
            SettingsSection { title:"Replay buffer"; subtitle:"Clips are saved on demand. Stopping the buffer discards unsaved footage." }
            RecorderPick { key:"duration"; label:"Duration"; values:Recorder.durations.map(n=>n+" s"); fallback:2; visible:!page.prefs.bufferSeconds }
            RecorderField { key:"bufferSeconds"; label:"Custom seconds"; hint:"2 to 86400 or blank for preset" }
            RecorderSwitch { key:"disk"; label:"Buffer to disk instead of RAM" }
            RecorderSwitch { key:"restart"; label:"Clear buffer after saving a full replay" }
            RecorderSwitch { key:"dateFolders"; label:"Group clips by date" }
            SettingsSection { title:"Short clips"; subtitle:"An optional second save button keeps just the most recent part of the replay." }
            RecorderField { key:"clipSeconds"; label:"Clip length (s)"; hint:"Blank to hide" }
        }
    }
    Component {
        id: files
        ColumnLayout {
            spacing:10
            SettingsSection { title:"Recordings"; subtitle:"Use a full path or a folder relative to home. Audio-only recordings use MP3." }
            RecorderPick { key:"format"; label:"Container"; values:Recorder.formats }
            RecorderField { key:"directory"; label:"Recording folder"; fallback:"~/videos/recordings" }
            DashCommand { section:"settings"; text:"Open recordings"; onTriggered:Recorder.openFolder(Recorder.folder) }
            SettingsSection { title:"Replay clips" }
            RecorderSwitch { key:"separateFolders"; label:"Use a separate replay folder" }
            RecorderField { visible:!!page.prefs.separateFolders; key:"replayDirectory"; label:"Replay folder"; fallback:"~/videos/replays" }
            DashCommand { visible:!!page.prefs.separateFolders; section:"settings"; text:"Open replays"; onTriggered:Recorder.openFolder(Recorder.replayFolder) }
            SettingsSection { title:"Metadata" }
            RecorderSwitch { key:"noMetadata"; label:"Omit personal metadata" }
            RecorderSwitch { key:"timestamp"; label:"Write first-frame timestamp file" }
        }
    }
    Component {
        id: advanced
        ColumnLayout {
            spacing:10
            SettingsSection { title:"Streaming"; subtitle:"A URL adds a stream button to the menu. URL and token stay in memory only. GSR receives the URL in its command line." }
            RecorderField { secret:true; key:"streamUrl"; label:"Stream URL"; hint:"RTMP, RTMPS, WHIP, SRT or UDP" }
            RecorderField { secret:true; key:"streamAuth"; label:"Auth token"; hint:"Optional bearer token" }
            RecorderPick { key:"streamFormat"; label:"Stream format"; values:["flv","mpegts","whip"] }
            SettingsSection { title:"FFmpeg"; subtitle:"Use key=value pairs separated by semicolons." }
            RecorderField { key:"muxOptions"; label:"Container" }
            RecorderField { key:"videoOptions"; label:"Video" }
            RecorderField { key:"audioOptions"; label:"Audio" }
            SettingsSection { title:"Extensions"; subtitle:"Use absolute paths to trusted files. GSR runs the script after saving and loads plugins at startup." }
            RecorderField { key:"postSave"; label:"After-save script" }
            RecorderField { key:"plugins"; label:"Plugins"; hint:"Separate .so paths with semicolons" }
            RecorderSwitch { key:"quiet"; label:"Suppress FPS and damage logs" }
            RecorderSwitch { key:"glDebug"; label:"OpenGL debugging" }
            SettingsSection { title:"Hardware capabilities" }
            Process {
                id: info
                command:["gpu-screen-recorder","--info"]
                stdout:StdioCollector {}
            }
            DashCommand { section:"settings"; text:info.running ? "Checking…" : "Check GSR support"; enabled:!info.running; onTriggered:info.running=true }
            DashMono {
                section:"settings"; Layout.fillWidth:true
                text: info.stdout.text.trim()
                maximumLineCount:500
                wrapMode:Text.WrapAnywhere
                visible:!!text
            }
        }
    }
}
