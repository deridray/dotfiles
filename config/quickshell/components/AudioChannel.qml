import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import "../services"

ColumnLayout {
    id: channel
    required property PwNode modelData
    readonly property bool input: modelData?.type === PwNodeType.AudioSource
    readonly property bool stream: modelData?.type === PwNodeType.AudioOutStream
    readonly property bool selected: !!modelData && !stream && modelData === (input ? Pipewire.defaultAudioSource : Pipewire.defaultAudioSink)
    readonly property var audio: modelData?.audio ?? null
    readonly property bool muted: !!audio?.muted
    readonly property string title: (stream && modelData.properties?.["application.name"])
        || modelData?.description || modelData?.nickname || modelData?.name || ""
    visible: !!modelData
    Layout.fillWidth: true
    spacing: 2

    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        Item {
            Layout.fillWidth: true
            implicitHeight: Math.max(24, name.implicitHeight)
            Rectangle {
                visible: !channel.stream
                width: 16
                height: 16
                radius: 8
                anchors.verticalCenter: parent.verticalCenter
                color: "transparent"
                border.color: channel.selected || pick.containsMouse ? Theme.primary : Theme.outline
                Rectangle {
                    anchors.centerIn: parent
                    width: 8
                    height: 8
                    radius: 4
                    color: Theme.primary
                    scale: channel.selected ? 1 : 0
                    Behavior on scale { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
                }
            }
            DashMono {
                id: name
                section: "controlCenter"
                anchors.fill: parent
                anchors.leftMargin: channel.stream ? 0 : 26
                verticalAlignment: Text.AlignVCenter
                text: channel.title
                color: channel.selected || pick.containsMouse ? Theme.primary : Theme.textOnSurface
            }
            MouseArea {
                id: pick
                anchors.fill: parent
                enabled: !channel.stream
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (channel.input) Pipewire.preferredDefaultAudioSource = channel.modelData;
                    else Pipewire.preferredDefaultAudioSink = channel.modelData;
                }
            }
        }
        DashCommand {
            section: "controlCenter"
            enabled: !!channel.audio
            glyph: channel.input ? (channel.muted ? "" : "") : (channel.muted ? "" : "")
            text: channel.muted ? "unmute" : "mute"
            onTriggered: channel.audio.muted = !channel.muted
        }
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: 12
        SettingSlider {
            id: volume
            Layout.fillWidth: true
            enabled: !!channel.audio
            accent: channel.muted ? Theme.outline : Theme.primary
            stepSize: 0.01
            value: channel.audio && !isNaN(channel.audio.volume) ? channel.audio.volume : 0
            onEdited: v => { if (channel.audio) channel.audio.volume = v; }
        }
        DashMono {
            section: "controlCenter"
            text: Math.round(volume.value * 100) + "%"
            Layout.preferredWidth: font.pixelSize * 3
            horizontalAlignment: Text.AlignRight
            color: channel.muted ? Theme.error : Theme.textOnSurfaceVariant
        }
    }
}
