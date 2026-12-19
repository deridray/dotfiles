import QtQuick
import QtQuick.Layouts
import "../services"

MouseArea {
    id: header
    required property string section
    required property string title
    property string panelId: section
    visible: Theme.headerVisible(panelId)
    signal dismissed()
    Layout.fillWidth: true
    implicitHeight: row.implicitHeight
    implicitWidth: row.implicitWidth
    cursorShape: Qt.PointingHandCursor
    onClicked: header.dismissed()

    RowLayout {
        id: row
        anchors.fill: parent
        DashMono {
            section: header.section
            text: "> " + header.title
            font.bold: true
            color: Theme.primary
            Layout.fillWidth: true
        }
        CloseCommand {
            section: header.section
            onTriggered: header.dismissed()
        }
    }
}
