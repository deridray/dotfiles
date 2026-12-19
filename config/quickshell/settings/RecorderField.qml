import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

RowLayout {
    id: field
    required property string key
    required property string label
    property string hint: ""
    property bool secret: false
    property string fallback: ""
    readonly property string saved: secret ? Recorder[key] : String(Recorder.options[key] ?? fallback)
    Layout.fillWidth: true
    DashMono { section: "settings"; text:field.label; Layout.preferredWidth:175 }
    TextInput {
        id: input
        Layout.fillWidth:true
        Layout.preferredHeight:34
        font.family:Theme.monoFamily
        font.pixelSize:Theme.fontSizeFor("settings")
        color:Theme.textOnSurface
        verticalAlignment:TextInput.AlignVCenter
        selectByMouse:true
        clip:true
        echoMode: field.secret ? TextInput.Password : TextInput.Normal
        text: field.saved
        onAccepted: focus = false
        onEditingFinished: {
            const next = text.trim();
            if (next !== field.saved) {
                if (field.secret) Recorder[field.key] = next;
                else if (!next) Theme.clearOverrideKey("recorder",field.key);
                else Theme.setOverride("recorder",field.key,next);
            }
            text = Qt.binding(() => field.saved);
        }
        DashMono {
            section:"settings"
            anchors.fill:parent
            verticalAlignment:Text.AlignVCenter
            visible:!input.text && !input.activeFocus
            text: field.hint
            color:Theme.textOnSurfaceVariant
        }
        Rectangle {
            anchors.bottom:parent.bottom
            width:parent.width; height:1
            color: input.activeFocus ? Theme.primary : Theme.outlineVariant
        }
    }
}
