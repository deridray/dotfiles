import QtQuick
import "../services"

Item {
    id: root

    property string screenName: ""

    readonly property var allTags: MangoService.tagsForScreen(screenName)
    readonly property bool hasVisibleTags: allTags.some(t => t.is_active || t.is_urgent || t.client_count > 0)
    readonly property string activeLayout: {
        if (!allTags) return "";
        for (let i = 0; i < allTags.length; i++) {
            if (allTags[i].is_active && allTags[i].layout)
                return allTags[i].layout;
        }
        return "";
    }

    readonly property var options: Theme.overrideFor("workspaces")
    readonly property bool iconsShown: Theme.iconsFor("workspaces")
    readonly property int marker: Theme.workspaceMarker
    readonly property var icons: ["󰋜", "󰖟", "󰆍", "󰅩", "󰍡", "󰎆", "󰉋", "󰊴", "󰒓", "󰈙"]
    readonly property int tagWidth: Math.max(20, Number(options.minWidth ?? (Theme.fontSizeFor("workspaces") + 10)))
    implicitWidth: mainRow.implicitWidth
    implicitHeight: Theme.barHeight - 8

    Row {
        id: mainRow
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.spacingFor("bar")

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.iconsShown
            text: " >"
            font.family: Theme.monoFamily
            font.pixelSize: Theme.px("workspaces", Theme.fontSize)
            font.bold: true
            color: Theme.accentFor("workspaces")
        }

        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.spacingFor("workspaces")
            Repeater {
                // Keep delegates alive across Mango snapshots so lines can animate both ways.
                model: root.allTags.length
                delegate: Item {
                    required property int index
                    readonly property var modelData: root.allTags[index] || {}
                    visible: isActive || isUrgent || isOccupied || (index === 0 && !root.hasVisibleTags)
                    readonly property bool isActive: Boolean(modelData.is_active)
                    readonly property bool isUrgent: Boolean(modelData.is_urgent)
                    readonly property bool isOccupied: modelData.client_count > 0

                    implicitWidth: Math.max(root.tagWidth, label.implicitWidth + 8)
                    implicitHeight: Theme.barHeight - 8

                    ModuleLine {
                        hovered: tagMouse.containsMouse
                        active: isActive
                        color: isUrgent ? Theme.error : Theme.accentFor("workspaces")
                    }

                    Text {
                        id: label
                        anchors.centerIn: parent
                        visible: root.marker !== 2 || Theme.hasFormat("workspaces")
                        text: Theme.formatText("workspaces", {
                            index: modelData.index,
                            windows: modelData.client_count || 0,
                            layout: modelData.layout || root.activeLayout,
                            icon: root.icons[(modelData.index - 1) % root.icons.length] || String(modelData.index)
                        }, root.marker === 1 ? root.icons[(modelData.index - 1) % root.icons.length] || String(modelData.index)
                            : root.marker === 3 ? String.fromCharCode(65 + index) : String(modelData.index))
                        font.family: root.marker === 1 || Theme.formatHasIcon("workspaces") ? Theme.monoFamily : Theme.fontFor("workspaces")
                        font.pixelSize: Theme.px("workspaces", root.marker === 1 ? Theme.iconSizeFor("workspaces") : Theme.fontSize)
                        font.weight: isActive || isUrgent ? Math.max(Theme.fontWeightFor("workspaces"), Font.Bold) : Theme.fontWeightFor("workspaces")
                        scale: tagMouse.pressed ? 0.88 : (isActive ? 1.05 : 1.0)
                        color: isUrgent
                            ? Theme.error
                            : (isActive
                                ? Theme.accentFor("workspaces")
                                : (isOccupied ? Theme.textOnSurface : Theme.textOnSurfaceVariant))

                        Behavior on color {
                            ColorAnimation { duration: 150 }
                        }
                        Behavior on scale {
                            NumberAnimation { duration: 130; easing.type: Easing.OutCubic }
                        }
                    }

                    Rectangle {
                        visible: root.marker === 2 && !Theme.hasFormat("workspaces")
                        anchors.centerIn: parent
                        width: Math.max(6, Theme.fontSizeFor("workspaces") * 0.55)
                        height: width
                        radius: width / 2
                        color: label.color
                        scale: tagMouse.pressed ? 0.8 : isActive ? 1.35 : 1
                        Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                    }

                    Rectangle {
                        visible: root.options.windowDots !== false
                            && !isUrgent && modelData.client_count > 1
                        width: Number(root.options.windowDotSize ?? 4)
                        height: Math.max(2, width / 2)
                        radius: Theme.radiusFor("workspaces")
                        color: isActive ? Theme.accentFor("workspaces") : Theme.outline
                        anchors {
                            horizontalCenter: parent.horizontalCenter
                            top: parent.top
                            topMargin: 3
                        }
                        opacity: isActive ? 1.0 : 0.7

                        Behavior on opacity {
                            NumberAnimation { duration: 140 }
                        }
                    }

                    MouseArea {
                        id: tagMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor

                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton) {
                                MangoService.toggleTag(modelData.index);
                            } else {
                                MangoService.activateTag(modelData.index);
                            }
                        }

                        onWheel: wheel => {
                            if (wheel.angleDelta.y > 0) {
                                MangoService.viewPrev();
                            } else if (wheel.angleDelta.y < 0) {
                                MangoService.viewNext();
                            }
                        }
                    }
                }
            }
        }

        // Active Mango layout indicator
        Item {
            visible: root.activeLayout !== "" && !root.options.hideLayout
            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: layoutText.implicitWidth + 14
            implicitHeight: Theme.barHeight - 8

            ModuleLine { hovered: layoutMouse.containsMouse }

            Text {
                id: layoutText
                anchors.centerIn: parent
                text: (root.iconsShown ? "󰕰  " : "") + root.activeLayout.toLowerCase()
                font.family: Theme.fontFor("workspaces")
                font.pixelSize: Theme.px("workspaces", Theme.fontSize - 1)
                font.weight: Theme.fontWeightFor("workspaces")
                scale: layoutMouse.pressed ? 0.9 : 1.0
                color: layoutMouse.containsMouse ? Theme.accentFor("workspaces") : Theme.textOnSurfaceVariant

                Behavior on color {
                    ColorAnimation { duration: 140 }
                }
                Behavior on scale {
                    NumberAnimation { duration: 110; easing.type: Easing.OutCubic }
                }
            }

            MouseArea {
                id: layoutMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: MangoService.switchLayout()
            }
        }
    }
}
