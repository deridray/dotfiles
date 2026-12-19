import QtQuick
import "../services"

Item {
    id: root
    readonly property int mode: Theme.overrideFor("language").displayMode ?? 0
    readonly property bool icons: Theme.iconsFor("language")
    visible: !!Indicators.code
    implicitWidth: row.implicitWidth + Theme.paddingFor("language") * 2
    implicitHeight: Theme.barHeight - 8
    ModuleLine { hovered: pointer.containsMouse }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.spacingFor("language")
        layoutDirection: root.mode === 1 ? Qt.RightToLeft : Qt.LeftToRight
        Text {
            visible: root.icons && root.mode !== 3 && !Theme.formatHasIcon("language")
            anchors.verticalCenter: parent.verticalCenter
            text: ""
            font.family: Theme.barIconFamily
            font.pixelSize: Theme.px("language", Theme.iconSizeFor("language"))
            color: Theme.accentFor("language")
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: Theme.hasFormat("language") || !root.icons || root.mode !== 2
            text: Theme.formatText("language", {
                value: Indicators.code, name: Indicators.layoutName, icon: ""
            }, Indicators.code)
            textFormat: Text.PlainText
            width: Math.min(implicitWidth, Theme.maxWidthFor("language", 220))
            elide: Text.ElideRight
            font.family: Theme.formatHasIcon("language") ? Theme.monoFamily : Theme.fontFor("language")
            font.pixelSize: Theme.fontSizeFor("language")
            font.weight: Theme.fontWeightFor("language")
            color: Theme.textOnSurface
        }
    }
    MouseArea {
        id: pointer
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Indicators.nextLayout()
    }
}
