import QtQuick
import Quickshell
import "../services"

Item {
    id: root

    property bool dashboardOpen: false
    signal clicked()
    readonly property var options: Theme.overrideFor("clock")
    readonly property string timePattern: ["HH:mm", "HH:mm:ss", "h:mm AP", "h:mm:ss AP"][options.timeFormat ?? 0]
    readonly property string datePattern: ["ddd dd MMM", "", "dd.MM.yyyy", "yyyy-MM-dd"][options.dateFormat ?? 0]
    readonly property bool icons: Theme.iconsFor("clock")

    implicitWidth: row.implicitWidth + Theme.paddingFor("clock") * 2 + Theme.spacingFor("clock")
    implicitHeight: Theme.barHeight - 8

    SystemClock {
        id: clock
        precision: root.timePattern.includes("ss") ? SystemClock.Seconds : SystemClock.Minutes
    }

    ModuleLine {
        hovered: mouseArea.containsMouse
    }

    Row {
        id: row
        anchors.centerIn: parent
        layoutDirection: root.options.timeFirst ? Qt.RightToLeft : Qt.LeftToRight
        spacing: Theme.spacingFor("clock") * 2
        scale: mouseArea.pressed ? 0.95 : 1.0

        Behavior on scale {
            NumberAnimation { duration: 110; easing.type: Easing.OutCubic }
        }

        Row {
            visible: !!root.datePattern
            spacing: Theme.spacingFor("clock")
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.icons
                text: "󰃭"
                font.family: Theme.monoFamily
                font.pixelSize: Theme.px("clock", Theme.iconSize - 1)
                color: Theme.primary
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.datePattern ? Qt.formatDateTime(clock.date, root.datePattern).toLowerCase() : ""
                font.family: Theme.fontFor("clock")
                font.pixelSize: Theme.px("clock", Theme.fontSize)
                color: Theme.textOnSurfaceVariant
            }
        }
        Row {
            spacing: Theme.spacingFor("clock")
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.icons
                text: "󰥔"
                font.family: Theme.monoFamily
                font.pixelSize: Theme.px("clock", Theme.iconSize - 1)
                color: Theme.primary
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatDateTime(clock.date, root.timePattern)
                font.family: Theme.fontFor("clock")
                font.pixelSize: Theme.px("clock", Theme.fontSize)
                font.weight: Font.DemiBold
                color: root.dashboardOpen ? Theme.primary : Theme.textOnSurface
                Behavior on color { ColorAnimation { duration: 150 } }
            }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
