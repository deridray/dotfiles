import QtQuick
import QtQuick.Layouts
import "../services"
import "." as Panels

Item {
    id: order
    required property Flickable viewport
    property string expanded: ""
    property string moving: ""
    property real pointerY: 0
    property string destination: ""
    property int insertion: 0
    property real lineY: 0
    implicitHeight: groups.implicitHeight
    Layout.fillWidth: true

    // Keep the delegates stable while dragging. Commit once, on release.
    function locate(y: real): void {
        pointerY = y;
        const local = mapFromItem(viewport, 0, y).y;
        for (let i = 0; i < zones.count; i++) {
            const group = zones.itemAt(i);
            if (i + 1 < zones.count && local >= zones.itemAt(i + 1).y) continue;
            destination = group.modelData;
            const rows = group.rows;
            for (let j = 0; j < rows.count; j++) {
                const row = rows.itemAt(j);
                if (local < group.y + row.y + row.height / 2) {
                    insertion = j;
                    lineY = group.y + row.y - 2;
                    return;
                }
            }
            insertion = rows.count;
            lineY = group.y + group.height - 1;
            return;
        }
    }

    function finish(commit: bool): void {
        const id = moving;
        moving = "";
        if (commit && id && destination) Theme.placeBarModule(id, destination, insertion);
    }

    Timer {
        interval: 16
        repeat: true
        running: !!order.moving && (order.pointerY < 32 || order.pointerY > order.viewport.height - 32)
        onTriggered: {
            const view = order.viewport;
            const delta = order.pointerY < 32 ? -6 : 6;
            view.contentY = Math.max(0, Math.min(view.contentHeight - view.height, view.contentY + delta));
            order.locate(order.pointerY);
        }
    }

    ColumnLayout {
        id: groups
        width: parent.width
        spacing: 4
        Repeater {
            id: zones
            model: ["left", "center", "right"]
            delegate: ColumnLayout {
                id: zone
                required property string modelData
                readonly property alias rows: modules
                Layout.fillWidth: true
                spacing: 3
                DashRule {}
                DashMono {
                    section: "settings"
                    text: zone.modelData
                    color: order.moving && order.destination === zone.modelData ? Theme.primary : Theme.textOnSurfaceVariant
                }
                Repeater {
                    id: modules
                    model: Theme.barModulesForZone(zone.modelData)
                    delegate: ColumnLayout {
                        id: moduleRow
                        required property string modelData
                        readonly property string key: modelData
                        Layout.fillWidth: true
                        spacing: 4
                        opacity: order.moving === key ? 0.35 : 1
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 18
                            Item {
                                Layout.fillWidth: true
                                implicitHeight: 32
                                DashMono {
                                    section: "settings"
                                    anchors.fill: parent
                                    verticalAlignment: Text.AlignVCenter
                                    text: "⠿  " + Theme.barModuleLabel(moduleRow.key).toLowerCase()
                                    color: grip.containsMouse ? Theme.primary : Theme.textOnSurface
                                }
                                MouseArea {
                                    id: grip
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    preventStealing: true
                                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                                    property real startY
                                    onPressed: mouse => {
                                        order.viewport.cancelFlick();
                                        startY = mapToItem(order.viewport, mouse.x, mouse.y).y;
                                    }
                                    onPositionChanged: mouse => {
                                        if (!pressed) return;
                                        const y = mapToItem(order.viewport, mouse.x, mouse.y).y;
                                        if (!order.moving && Math.abs(startY - y) < 5) return;
                                        order.moving = moduleRow.key;
                                        order.locate(y);
                                    }
                                    onReleased: mouse => {
                                        if (!order.moving) return;
                                        const pos = mapToItem(order.viewport, mouse.x, mouse.y);
                                        order.locate(pos.y);
                                        order.finish(pos.x >= 0 && pos.x <= order.viewport.width &&
                                            pos.y >= 0 && pos.y <= order.viewport.height);
                                    }
                                    onCanceled: order.finish(false)
                                }
                            }
                            DashCommand {
                                section: "settings"
                                text: Theme.iconsFor(moduleRow.key) ? "icons:on " : "icons:off"
                                onTriggered: Theme.setOverride(moduleRow.key, "icons", !Theme.iconsFor(moduleRow.key))
                            }
                            DashCommand {
                                section: "settings"
                                text: order.expanded === moduleRow.key ? "done  " : "format"
                                onTriggered: {
                                    order.expanded = order.expanded === moduleRow.key ? "" : moduleRow.key;
                                    if (order.expanded) Qt.callLater(moduleRow.reveal);
                                }
                            }
                            DashCommand {
                                section: "settings"
                                text: "remove"
                                onTriggered: Theme.setBarModuleEnabled(moduleRow.key, false)
                            }
                        }
                        function reveal(): void {
                            const bottom = mapToItem(order.viewport, 0, height).y;
                            if (bottom > order.viewport.height)
                                order.viewport.contentY += bottom - order.viewport.height;
                        }
                        Loader {
                            Layout.fillWidth: true
                            Layout.leftMargin: 18
                            active: order.expanded === moduleRow.key
                            visible: active
                            sourceComponent: Component { Panels.ModuleFormat { moduleId: moduleRow.key } }
                        }
                    }
                }
                DashMono {
                    section: "settings"
                    visible: modules.count === 0
                    color: Theme.textOnSurfaceVariant
                    text: "drop here"
                    Layout.minimumHeight: 28
                }
            }
        }
    }
    Rectangle {
        visible: !!order.moving
        width: parent.width
        height: 2
        y: order.lineY
        color: Theme.primary
    }
    Rectangle {
        visible: !!order.moving
        width: dragName.implicitWidth + 22
        height: 28
        x: 12
        y: order.pointerY + order.viewport.contentY - order.y - height / 2
        color: Theme.primary
        DashMono {
            id: dragName
            section: "settings"
            anchors.centerIn: parent
            text: Theme.barModuleLabel(order.moving).toLowerCase()
            color: Theme.textOnPrimary
        }
    }
}
