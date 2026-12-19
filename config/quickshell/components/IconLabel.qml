import QtQuick
import "../services"

DashMono {
    id: label
    property string glyph: ""
    leftPadding: glyph ? symbol.implicitWidth + (text ? 8 : 0) : 0

    Loader {
        id: symbol
        active: !!label.glyph
        sourceComponent: Text {
            text: label.glyph
            font.family: text === "" ? "Font Awesome 7 Brands" : Theme.barIconFamily
            font.pixelSize: label.font.pixelSize
            color: label.color
        }
        anchors.verticalCenter: parent.verticalCenter
        x: label.horizontalAlignment === Text.AlignHCenter
            ? Math.max(0, (label.width - label.leftPadding - label.contentWidth) / 2) : 0
    }
}
