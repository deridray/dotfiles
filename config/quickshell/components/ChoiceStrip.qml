import QtQuick
import QtQuick.Layouts
import "../services"

RowLayout {
    id: strip
    property string section: "settings"
    property bool selectOnHover: false
    property bool iconsOnly: false
    property bool preserveCase: false
    property var glyphs: []
    required property var choices
    required property int selected
    signal picked(int index)
    spacing: 4

    Repeater {
        model: strip.choices
        delegate: Item {
            id: option
            required property int index
            required property string modelData
            Accessible.name: modelData
            Accessible.role: Accessible.Button
            Accessible.onPressAction: strip.picked(index)
            readonly property bool active: strip.selected === index
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            implicitHeight: Math.max(32, label.implicitHeight + 12)

            IconLabel {
                glyph: strip.glyphs[option.index] ?? ""
                id: label
                section: strip.section
                anchors.centerIn: parent
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: strip.iconsOnly && glyph ? "" : strip.preserveCase ? option.modelData : option.modelData.toLowerCase()
                font.bold: option.active
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 10
                color: option.active ? Theme.primary : mouse.containsMouse ? Theme.textOnSurface : Theme.textOnSurfaceVariant
                scale: mouse.pressed ? 0.96 : 1
                Behavior on color { ColorAnimation { duration: 120 } }
                Behavior on scale { NumberAnimation { duration: 100 } }
            }
            ModuleLine { active: option.active; hovered: mouse.containsMouse }
            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: if (strip.selectOnHover && !option.active) strip.picked(option.index)
                onClicked: strip.picked(option.index)
            }
        }
    }
}
