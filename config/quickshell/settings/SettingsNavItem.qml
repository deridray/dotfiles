import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

Rectangle {
    id: row
    required property string icon
    required property string label
    required property bool active
    property string detail: ""
    signal triggered()
    implicitHeight: Math.max(36, labels.implicitHeight + 12)
    radius: Math.min(10, Theme.radiusFor("settings"))
    color: active ? Qt.alpha(Theme.primary, 0.16) : pointer.containsMouse ? Theme.surfaceContainer : "transparent"
    Behavior on color { ColorAnimation { duration: Theme.animationMs(110, "settings") } }
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        spacing: 10
        DashMono {
            section: "settings"
            text: row.icon
            color: row.active ? Theme.primary : Theme.textOnSurfaceVariant
            Layout.preferredWidth: 22
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: Theme.fontSizeFor("settings") + 2
        }
        ColumnLayout {
            id: labels
            Layout.fillWidth: true
            spacing: 3
            DashMono {
                section: "settings"
                text: row.label
                Layout.fillWidth: true
                color: row.active ? Theme.primary : Theme.textOnSurface
                font.bold: row.active
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 11
            }
            DashMono {
                section: "settings"
                visible: !!row.detail
                text: row.detail
                Layout.fillWidth: true
                color: Theme.textOnSurfaceVariant
                font.pixelSize: Math.max(11, Theme.fontSizeFor("settings") - 2)
            }
        }
    }
    MouseArea {
        id: pointer
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: row.triggered()
    }
}
