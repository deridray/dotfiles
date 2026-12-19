import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

ColumnLayout {
    id: section
    required property string title
    property string subtitle: ""
    Layout.fillWidth: true
    Layout.topMargin: 8
    spacing: 4
    RowLayout {
        spacing: 14
        DashMono {
            section: "settings"
            text: section.title
            color: Theme.primary
            font.bold: true
        }
        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.outlineVariant }
    }
    DashMono {
        section: "settings"
        Layout.fillWidth: true
        visible: !!section.subtitle
        text: section.subtitle
        maximumLineCount: 3
        wrapMode: Text.WordWrap
        font.pixelSize: Math.max(11, Theme.fontSizeFor("settings") - 2)
        color: Theme.textOnSurfaceVariant
    }
}
