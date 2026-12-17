import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: root
    property bool open: false
    property int selectedIndex: 0
    property var images: []
    property string status: ""
    property string query: ""
    readonly property var filteredImages: {
        const q = query.trim().toLowerCase();
        return q ? images.filter(item => item.name.toLowerCase().includes(q)) : images;
    }
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    visible: open
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell-wallpaper"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function close() { open = false }
    function refresh() {
        listProc.command = ["python", Quickshell.shellPath("wallpaper-provider.py"), "list", directory.text];
        listProc.running = true;
        status = "loading wallpapers…";
    }
    function applySelected() {
        const item = filteredImages[selectedIndex];
        if (!item) return;
        applyProc.command = ["python", Quickshell.shellPath("wallpaper-provider.py"), "set", Theme.wallpaperProvider, item.path];
        applyProc.running = true;
    }
    function move(delta) {
        if (!filteredImages.length) return;
        selectedIndex = (selectedIndex + delta + filteredImages.length) % filteredImages.length;
        grid.positionViewAtIndex(selectedIndex, GridView.Contain);
    }
    Component.onCompleted: { directory.text = Theme.wallpaperDirectory; refresh(); }
    onOpenChanged: if (open) Qt.callLater(() => search.forceActiveFocus())

    Process {
        id: listProc
        stdout: StdioCollector { waitForEnd: true; onStreamFinished: {
            try { root.images = JSON.parse(text); root.status = root.images.length ? "" : "no wallpapers found"; root.selectedIndex = Math.min(root.selectedIndex, root.images.length - 1); }
            catch(e) { root.images = []; root.status = "could not read directory"; }
        } }
    }
    Process {
        id: applyProc
        onExited: code => root.status = code === 0 ? "wallpaper changed" : "provider unavailable or failed"
    }

    MouseArea { anchors.fill: parent; onClicked: root.close() }
    PanelCard {
        id: card
        section: "launcher"
        anchors.centerIn: parent
        width: Math.min(parent.width - 24, 760)
        height: Math.min(parent.height - 24, 640)
        Component.onCompleted: { enter(); forceActiveFocus(); }
        Keys.onEscapePressed: root.close()
        Keys.onUpPressed: root.move(-Theme.wallpaperColumns)
        Keys.onDownPressed: root.move(Theme.wallpaperColumns)
        Keys.onLeftPressed: root.move(-1)
        Keys.onRightPressed: root.move(1)
        Keys.onReturnPressed: root.applySelected()
        Keys.onEnterPressed: root.applySelected()
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: mouse => mouse.accepted = true }
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 8
            ConsoleHeader { section: "launcher"; title: "󰸉  wallpaper"; onDismissed: root.close() }
            TextInput {
                id: search
                Layout.fillWidth: true
                color: Theme.textOnSurface
                font.family: Theme.monoFamily
                font.pixelSize: Theme.fontSizeFor("launcher")
                focus: true
                selectByMouse: true
                onTextChanged: { root.query = text; root.selectedIndex = 0; grid.positionViewAtIndex(0, GridView.Beginning); }
                Keys.onEscapePressed: if (text) clear(); else root.close()
                Keys.onUpPressed: root.move(-Theme.wallpaperColumns)
                Keys.onDownPressed: root.move(Theme.wallpaperColumns)
                Keys.onLeftPressed: root.move(-1)
                Keys.onRightPressed: root.move(1)
                Keys.onReturnPressed: root.applySelected()
                Text { anchors.fill: parent; visible: !search.text; text: "search wallpapers…"; color: Theme.outline; font: search.font }
            }
            RowLayout {
                DashMono { text: "directory"; Layout.preferredWidth: 90 }
                TextInput {
                    id: directory
                    Layout.fillWidth: true
                    color: Theme.textOnSurface
                    font.family: Theme.monoFamily
                    selectByMouse: true
                    onAccepted: { Theme.wallpaperDirectory = text; Theme.saveAppearance(); root.refresh(); card.forceActiveFocus(); }
                }
                DashCommand { text: "scan"; onTriggered: { Theme.wallpaperDirectory = directory.text; Theme.saveAppearance(); root.refresh(); } }
            }
            RowLayout {
                DashMono { text: "provider"; Layout.preferredWidth: 90 }
                ChoiceStrip {
                    id: provider
                    Layout.fillWidth: true
                    choices: ["awww", "hyprpaper", "mpvpaper"]
                    selected: Math.max(0, choices.indexOf(Theme.wallpaperProvider))
                    onPicked: index => { Theme.wallpaperProvider = choices[index]; Theme.saveAppearance(); }
                }
            }
            DashRule {}
            GridView {
                id: grid
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                flow: GridView.FlowLeftToRight
                cellWidth: Theme.wallpaperLayout === "row"
                    ? Theme.wallpaperPreviewSize * 1.55 : width / Theme.wallpaperColumns
                cellHeight: Theme.wallpaperLayout === "row"
                    ? height : Theme.wallpaperPreviewSize + 42
                model: root.filteredImages
                delegate: Rectangle {
                    required property int index
                    required property var modelData
                    width: grid.cellWidth - 8
                    height: grid.cellHeight - 8
                    color: index === root.selectedIndex ? Qt.alpha(Theme.primary, 0.18) : Theme.surfaceContainer
                    border.width: index === root.selectedIndex ? 1 : 0
                    border.color: Theme.primary
                    Column {
                        anchors.fill: parent
                        anchors.margins: 5
                        spacing: 4
                        Image {
                            width: parent.width
                            height: Theme.wallpaperLayout === "row"
                                ? Math.max(60, parent.height - 24) : Theme.wallpaperPreviewSize
                            source: "file://" + modelData.path
                            sourceSize: Qt.size(360, 240)
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            cache: true
                        }
                        Text {
                            width: parent.width
                            text: modelData.name
                            color: index === root.selectedIndex ? Theme.primary : Theme.textOnSurfaceVariant
                            font.family: Theme.monoFamily
                            font.pixelSize: 10
                            elide: Text.ElideMiddle
                            horizontalAlignment: Text.AlignHCenter
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            if (root.selectedIndex === index) root.applySelected();
                            else { root.selectedIndex = index; grid.forceActiveFocus(); }
                        }
                    }
                }
                DashMono { anchors.centerIn: parent; visible: !grid.count; text: root.status || "no wallpapers found" }
            }
            DashRule {}
            RowLayout {
                DashMono { Layout.fillWidth: true; text: root.status || "[arrows] browse   [enter] apply   [esc] close"; color: Theme.textOnSurfaceVariant }
                DashCommand { text: "apply"; enabled: root.filteredImages.length > 0; onTriggered: root.applySelected() }
            }
        }
    }
}
