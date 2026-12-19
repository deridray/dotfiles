import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic as Controls
import "../services"
import "../components"
import "../services/DisplayLayout.js" as Screens

ColumnLayout {
    id: page
    spacing: 10
    readonly property var output: Displays.current
    readonly property var modes: output?.modes ?? []
    function resolution(m) { return m.width + " × " + m.height }
    readonly property var sizes: Array.from(new Set(modes.map(m=>resolution(m))))
    readonly property var rates: modes.filter(m=>resolution(m) === resolution(output.mode)).sort((a,b)=>b.hz-a.hz)
    Component.onCompleted: Displays.scan()

    RowLayout {
        spacing: 18
        Layout.fillWidth: true
        DashMono {
            Layout.fillWidth: true
            section: "settings"
            text: Displays.seconds ? "Keep changes?  " + Displays.seconds + " s" : Displays.busy ? "Updating displays…" : "Active displays"
        }
        DashCommand {
            section: "settings"
            enabled: !Displays.busy
            text: Displays.seconds ? "revert" : "scan"
            onTriggered: Displays.seconds ? Displays.revert() : Displays.scan()
        }
        DashCommand {
            section: "settings"
            enabled: !Displays.busy && Displays.dirty
            text: Displays.seconds ? "keep" : "preview"
            onTriggered: Displays.seconds ? Displays.keep() : Displays.preview()
        }
    }
    DashMono {
        visible: !!text
        section: "settings"
        Layout.fillWidth: true
        text: Displays.message
    }
    Rectangle {
        id: canvas
        visible: Displays.outputs.length > 1
        Layout.fillWidth: true
        Layout.preferredHeight: 190
        color: Theme.surfaceContainer
        radius: Theme.radiusFor("settings")
        readonly property real spanX: Math.max(1,...Displays.outputs.map(o=>o.x+o.w))
        readonly property real spanY: Math.max(1,...Displays.outputs.map(o=>o.y+o.h))
        readonly property real ratio: Math.min((width-36)/spanX,(height-36)/spanY)
        Repeater {
            model: Displays.outputs
            delegate: Rectangle {
                id: tile
                required property var modelData
                required property int index
                readonly property bool selected: Displays.selected === index
                x: (canvas.width-canvas.spanX*canvas.ratio)/2 + modelData.x*canvas.ratio + pointer.dx
                y: (canvas.height-canvas.spanY*canvas.ratio)/2 + modelData.y*canvas.ratio + pointer.dy
                width: Math.max(2,modelData.w*canvas.ratio-2)
                height: Math.max(2,modelData.h*canvas.ratio-2)
                z: selected ? 1 : 0
                color: selected ? Theme.primary : Theme.surfaceContainerHighest
                radius: 6
                DashMono {
                    anchors.centerIn: parent
                    width: parent.width-4
                    horizontalAlignment: Text.AlignHCenter
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 8
                    color: tile.selected ? Theme.textOnPrimary : Theme.textOnSurface
                    text: tile.modelData.name
                }
                MouseArea {
                    id: pointer
                    anchors.fill: parent
                    enabled: Displays.editing
                    preventStealing: true
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    property point start
                    property real dx: 0
                    property real dy: 0
                    onPressed: mouse => {
                        Displays.selected = tile.index
                        start = mapToItem(canvas,mouse.x,mouse.y)
                    }
                    onPositionChanged: mouse => {
                        if (!pressed) return
                        const p = mapToItem(canvas,mouse.x,mouse.y)
                        dx = p.x-start.x
                        dy = p.y-start.y
                    }
                    onCanceled: { dx=0; dy=0 }
                    onReleased: {
                        if (Math.abs(dx)+Math.abs(dy)>4)
                            Displays.outputs = Screens.dock(Displays.outputs,tile.index,
                                tile.modelData.x+dx/canvas.ratio,tile.modelData.y+dy/canvas.ratio)
                        else { dx=0; dy=0 }
                    }
                }
            }
        }
    }
    DashMono {
        visible: canvas.visible
        text: "Drag displays to arrange them. Edges snap on release."
        color: Theme.textOnSurfaceVariant
        section: "settings"
    }
    SettingsSection {
        visible: !!page.output
        title: [page.output?.name,page.output?.model].filter(Boolean).join("  ·  ")
        subtitle: page.output ? "Position  " + page.output.x + ", " + page.output.y + "     Logical size  " + page.output.w + " × " + page.output.h : ""
    }
    component Picker: RowLayout {
        id: picker
        required property string label
        required property var options
        required property int selection
        signal picked(int i)
        Layout.fillWidth: true
        DashMono { section:"settings"; text:picker.label; Layout.preferredWidth:160 }
        Controls.ComboBox {
            id: box
            Layout.fillWidth:true
            model:picker.options
            currentIndex:picker.selection
            onActivated: i => picker.picked(i)
            readonly property real rounding: Math.min(10, Theme.radiusFor("settings"))
            implicitHeight: Math.max(34, Theme.fontSizeFor("settings") + 16)
            leftPadding: 12
            rightPadding: 34
            hoverEnabled: true
            background: Rectangle {
                radius: box.rounding
                color: box.hovered ? Theme.surfaceContainerHighest : Theme.surfaceContainer
                border.color: box.popup.visible || box.visualFocus ? Theme.primary : Theme.outlineVariant
            }
            contentItem: DashMono {
                section: "settings"
                text: box.displayText
                verticalAlignment: Text.AlignVCenter
            }
            indicator: DashMono {
                section: "settings"
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: box.popup.visible ? "⌃" : "⌄"
                color: Theme.primary
            }
            delegate: Controls.ItemDelegate {
                id: choice
                required property int index
                required property string modelData
                width: box.popup.availableWidth
                height: box.implicitHeight
                leftPadding: 10
                rightPadding: 10
                highlighted: box.highlightedIndex === index
                contentItem: DashMono {
                    section: "settings"
                    text: choice.modelData
                    verticalAlignment: Text.AlignVCenter
                    color: choice.highlighted ? Theme.textOnPrimary
                        : choice.index === box.currentIndex ? Theme.primary : Theme.textOnSurface
                }
                background: Rectangle {
                    radius: Math.max(0, box.rounding - 4)
                    color: choice.highlighted ? Theme.primary : "transparent"
                }
            }
            popup: Controls.Popup {
                y: box.height + 4
                width: box.width
                padding: 5
                margins: 8
                implicitHeight: Math.min(8, box.count) * box.implicitHeight + 2 * padding
                background: Rectangle {
                    color: Qt.alpha(Theme.surfaceContainer, 1)
                    border.color: Theme.outlineVariant
                    radius: box.rounding
                }
                contentItem: ListView {
                    clip: true
                    model: box.popup.visible ? box.delegateModel : null
                    currentIndex: box.highlightedIndex
                    boundsBehavior: Flickable.StopAtBounds
                    Controls.ScrollBar.vertical: Controls.ScrollBar { width: 5 }
                }
            }
        }
    }
    ColumnLayout {
        visible: !!page.output
        enabled: Displays.editing
        Layout.fillWidth:true
        spacing: 10
        Picker {
            label:"Resolution"
            options:page.sizes
            selection:page.output ? options.indexOf(page.resolution(page.output.mode)) : -1
            onPicked: i => {
                const matching = page.modes.filter(m=>page.resolution(m)===options[i])
                const mode = matching.find(m=>m.hz===page.output.mode.hz) || matching.find(m=>m.preferred) || matching[0]
                if (mode) Displays.edit({mode:mode})
            }
        }
        Picker {
            label:"Refresh rate"
            options:page.rates.map(m=>m.hz+" Hz")
            selection:page.rates.findIndex(m=>m.hz===page.output.mode.hz)
            onPicked: i => Displays.edit({mode:page.rates[i]})
        }
        Picker {
            label:"Rotation"
            options:["Normal","90° left","180°","90° right","Flipped","Flipped · 90°","Flipped · 180°","Flipped · 270°"]
            selection:page.output?.rr ?? 0
            onPicked: i => Displays.edit({rr:i})
        }
        RowLayout {
            DashMono { section:"settings"; text:"Scale"; Layout.preferredWidth:160 }
            SettingSlider {
                Layout.fillWidth:true
                from:0.5; to:3; stepSize:0.05
                value:page.output?.scale ?? 1
                onEdited: v => Displays.edit({scale:v})
            }
            DashMono { section:"settings"; text: Math.round((page.output?.scale ?? 1)*100)+"%" }
        }
        RowLayout {
            DashMono { section:"settings"; text:"Variable refresh rate"; Layout.fillWidth:true }
            PanelSwitch {
                checked:page.output?.vrr ?? false
                onToggled: Displays.edit({vrr:!checked})
            }
        }
    }
}
