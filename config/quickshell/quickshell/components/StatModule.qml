import QtQuick
import "../services"

Item {
    id: root
    readonly property bool icons: Theme.iconsFor(root.metric)
    readonly property int displayMode: Theme.overrideFor(root.metric).displayMode ?? 0

    required property string metric
    required property string glyph
    required property color accent
    required property real percentValue

    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    implicitWidth: row.implicitWidth + Theme.paddingFor(root.metric) * 2
    implicitHeight: Theme.barHeight - 8

    Row {
        id: row
        layoutDirection: root.displayMode === 1 ? Qt.RightToLeft : Qt.LeftToRight
        anchors.centerIn: parent
        spacing: Theme.spacingFor(root.metric)

        Text {
            visible: root.icons
            anchors.verticalCenter: parent.verticalCenter
            text: root.glyph
            font.family: Theme.monoFamily
            font.pixelSize: Theme.px(root.metric, Theme.iconSize - 1)
            color: root.accent
        }

        Text {
            visible: !root.icons || root.displayMode !== 2
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignRight
            width: Math.ceil(font.pixelSize * 2.5)
            text: root.percentValue >= 0 ? (Math.round(root.percentValue) + "%") : "—"
            font.family: Theme.fontFor(root.metric)
            font.pixelSize: Theme.px(root.metric, Theme.fontSize - 1)
            font.weight: Font.Medium
            color: Theme.textOnSurface
        }
    }
}
