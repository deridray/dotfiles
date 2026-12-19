import QtQuick
import Quickshell
import "../services"

Item {
    id: root

    property bool dashboardOpen: false
    signal clicked()
    readonly property var options: Theme.overrideFor("clock")
    readonly property string basePattern: options.timePattern || ["HH:mm", "HH:mm:ss", "h:mm AP", "h:mm:ss AP"][options.timeFormat ?? 0]
    readonly property string timePattern: dashboardOpen && Theme.keepBarFor("dashboard") && !basePattern.includes("s")
        ? basePattern.replace(/m{1,2}/, "$&:ss") : basePattern
    readonly property string datePattern: options.datePattern || ["ddd dd MMM", "", "dd.MM.yyyy", "yyyy-MM-dd"][options.dateFormat ?? 0]
    readonly property bool icons: Theme.iconsFor("clock")

    implicitWidth: row.implicitWidth + Theme.paddingFor("clock") * 2 + Theme.spacingFor("clock")
    implicitHeight: Theme.barHeight - 8

    SystemClock {
        id: clock
        precision: root.timePattern.includes("ss") ? SystemClock.Seconds : SystemClock.Minutes
    }

    ModuleLine {
        hovered: root.parent?.lineHovered ?? false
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
            visible: !!root.datePattern && !Theme.hasFormat("clock")
            spacing: Theme.spacingFor("clock")
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.icons
                text: "󰃭"
                font.family: Theme.monoFamily
                font.pixelSize: Theme.px("clock", Theme.iconSizeFor("clock") - 1)
                color: Theme.accentFor("clock")
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.datePattern ? (root.options.dateCase === 1
                    ? Qt.formatDateTime(clock.date, root.datePattern)
                    : Qt.formatDateTime(clock.date, root.datePattern).toLowerCase()) : ""
                font.family: Theme.fontFor("clock")
                font.pixelSize: Theme.px("clock", Theme.fontSize)
                font.weight: Theme.fontWeightFor("clock")
                color: Theme.textOnSurfaceVariant
            }
        }
        Row {
            visible: !Theme.hasFormat("clock")
            spacing: Theme.spacingFor("clock")
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.icons
                text: "󰥔"
                font.family: Theme.monoFamily
                font.pixelSize: Theme.px("clock", Theme.iconSizeFor("clock") - 1)
                color: Theme.accentFor("clock")
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatDateTime(clock.date, root.timePattern)
                font.family: Theme.fontFor("clock")
                font.pixelSize: Theme.px("clock", Theme.fontSize)
                font.weight: Math.max(Theme.fontWeightFor("clock"), Font.DemiBold)
                color: root.dashboardOpen ? Theme.accentFor("clock") : Theme.textOnSurface
                Behavior on color { ColorAnimation { duration: 150 } }
            }
        }
        Text {
            visible: Theme.hasFormat("clock")
            anchors.verticalCenter: parent.verticalCenter
            text: Theme.formatText("clock", {
                time: Qt.formatDateTime(clock.date, root.timePattern),
                date: root.datePattern ? Qt.formatDateTime(clock.date, root.datePattern) : "",
                icon: "󰥔"
            }, "")
            width: Math.min(implicitWidth, Theme.maxWidthFor("clock", 320))
            elide: Text.ElideRight
            font.family: Theme.formatHasIcon("clock") ? Theme.monoFamily : Theme.fontFor("clock")
            font.pixelSize: Theme.px("clock", Theme.fontSize)
            font.weight: Theme.fontWeightFor("clock")
            color: root.dashboardOpen ? Theme.accentFor("clock") : Theme.textOnSurface
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: root.parent.clearHighlight()
        onClicked: root.clicked()
    }
}
