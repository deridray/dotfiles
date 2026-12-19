import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import "../services"

Item {
    id: root

    readonly property bool showIcons: Theme.iconsFor("tray")
    readonly property int displayMode: Theme.overrideFor("tray").displayMode ?? 0
    readonly property bool hasItems: repeater.count > 0

    visible: hasItems
    implicitWidth: row.implicitWidth
    implicitHeight: Theme.barHeight - 1

    required property var targetScreen
    property Item activeTrayItem: null

    TrayMenuPopup {
        id: trayMenu
        screen: root.targetScreen
        onClosedByPopup: {
            root.activeTrayItem = null;
        }
    }

    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.spacingFor("tray")

        Repeater {
            id: repeater
            model: SystemTray.items

            delegate: Item {
                id: trayBtn
                required property SystemTrayItem modelData

                readonly property bool isMenuOpen: trayMenu.open && root.activeTrayItem === trayBtn

                anchors.verticalCenter: parent ? parent.verticalCenter : undefined
                implicitWidth: Math.max(22, content.implicitWidth + Theme.paddingFor("tray") * 2 - 4)
                implicitHeight: Theme.barHeight - 8

                ModuleLine { hovered: trayMouse.containsMouse; active: trayBtn.isMenuOpen }

                Row {
                    id: content
                    anchors.centerIn: parent
                    spacing: 4
                    scale: trayMouse.pressed ? 0.86 : (trayMouse.containsMouse ? 1.06 : 1.0)
                    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                    IconImage {
                        visible: root.showIcons
                        anchors.verticalCenter: parent.verticalCenter
                        implicitSize: Theme.iconSizeFor("tray")
                        source: modelData.icon
                        asynchronous: true
                    }
                    Text {
                        visible: Theme.hasFormat("tray") || !root.showIcons || root.displayMode !== 0
                        readonly property string title: modelData.title || modelData.tooltipTitle || modelData.id || "app"
                        text: Theme.formatText("tray", {
                            title: title,
                            initials: title.slice(0, 2).toUpperCase()
                        }, root.displayMode === 2 ? title : title.slice(0, 2).toUpperCase())
                        textFormat: Text.PlainText
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, Theme.maxWidthFor("tray", 100))
                        elide: Text.ElideRight
                        font.family: Theme.fontFor("tray")
                        font.pixelSize: Theme.px("tray", Theme.fontSize - 1)
                        font.weight: Theme.fontWeightFor("tray")
                        color: trayMouse.containsMouse ? Theme.primary : Theme.textOnSurface
                    }
                }

                MouseArea {
                    id: trayMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    cursorShape: Qt.PointingHandCursor

                    function openContextMenu(): void {
                        if (!modelData.hasMenu || !modelData.menu) return;
                        if (trayBtn.isMenuOpen) {
                            trayMenu.closeMenu();
                            return;
                        }
                        root.activeTrayItem = trayBtn;
                        const label = modelData.tooltipTitle || modelData.title || modelData.id || "";
                        trayMenu.openFor(trayBtn, modelData.menu, label);
                    }

                    onClicked: mouse => {
                        if (mouse.button === Qt.MiddleButton) {
                            modelData.secondaryActivate();
                        } else if (modelData.hasMenu && modelData.menu) {
                            openContextMenu();
                        } else if (mouse.button === Qt.LeftButton) {
                            modelData.activate();
                        }
                    }

                    onWheel: wheel => {
                        const delta = wheel.angleDelta.y !== 0 ? wheel.angleDelta.y : wheel.angleDelta.x;
                        modelData.scroll(delta, wheel.angleDelta.y === 0);
                    }
                }
            }
        }
    }
}
