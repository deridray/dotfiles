import QtQuick
import QtQuick.Layouts
import "../services"

Text {
    property string section: "dashboard"
    font.family: Theme.overrideFor(section).font || Theme.monoFamily
    font.pixelSize: Theme.fontSizeFor(section)
    font.weight: Theme.fontWeightFor(section)
    color: Theme.textOnSurface
    textFormat: Text.PlainText
    elide: Text.ElideRight
    maximumLineCount: 1
}
