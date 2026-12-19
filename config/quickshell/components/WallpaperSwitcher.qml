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
    property string applyingPath: ""
    property int warmIndex: 0
    property var thumbQueue: []
    property var thumbUrls: ({})
    readonly property string thumbnailDir: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache")
        + "/quickshell/wallpaper-thumbnails"
    readonly property var filteredImages: {
        const q = query.trim().toLowerCase();
        return q ? images.filter(item => item.name.toLowerCase().includes(q)) : images;
    }
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    visible: open || card.reveal > 0
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell-wallpaper"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    signal dismissed()
    function close() { open = false }
    function refresh() {
        thumbQueue = [];
        thumbUrls = ({});
        listProc.command = ["python", Quickshell.shellPath("wallpaper-provider.py"), "list", directory.text];
        listProc.running = true;
        status = "loading wallpapers…";
    }
    function applySelected() {
        if (applyProc.running) return;
        const item = filteredImages[selectedIndex];
        if (!item) return;
        applyingPath = item.path;
        warmWallpaper(item);
        applyProc.command = ["python", Quickshell.shellPath("wallpaper-provider.py"), "set", item.path];
        applyProc.running = true;
    }

    function warmWallpaper(item): void {
        if (!item?.path || wallpaperCache.running) return;
        const key = Qt.md5(item.path);
        wallpaperCache.currentKey = key;
        wallpaperCache.currentPath = item.path;
        wallpaperCache.command = ["sh", "-c",
            'mkdir -p -- "$1"; test -s "$1/$3.jpg" || magick -limit thread 2 "$2[0]" -thumbnail "480x320>" -strip "jpg:$1/$3.jpg"',
            "wallpaper-thumb", root.thumbnailDir, item.path, key];
        wallpaperCache.running = true;
    }
    Process {
        id: wallpaperCache
        property string currentKey: ""
        property string currentPath: ""
        onExited: code => {
            if (code === 0) {
                const next = Object.assign({}, root.thumbUrls);
                next[currentPath] = "file://" + root.thumbnailDir + "/" + currentKey + ".jpg";
                root.thumbUrls = next;
            }
            root.warmNextWallpaper();
        }
    }
    function warmNextWallpaper(): void {
        while (warmIndex < thumbQueue.length) {
            const item = thumbQueue[warmIndex++];
            if (thumbUrls[item.path]) continue;
            warmWallpaper(item);
            if (wallpaperCache.running) return;
        }
    }
    function move(delta) {
        if (!filteredImages.length) return;
        selectedIndex = (selectedIndex + delta + filteredImages.length) % filteredImages.length;
        grid.positionViewAtIndex(selectedIndex, GridView.Contain);
    }
    Component.onCompleted: { directory.text = Theme.wallpaperDirectory; refresh(); }
    onOpenChanged: {
        if (open) {
            card.enter();
            Qt.callLater(() => search.forceActiveFocus());
        } else if (card) {
            card.leave();
        }
    }

    Process {
        id: listProc
        stdout: StdioCollector { waitForEnd: true; onStreamFinished: {
            try {
                root.images = JSON.parse(text);
                root.thumbQueue = root.images.slice();
                root.warmIndex = 0;
                root.warmNextWallpaper();
                root.status = root.images.length ? "" : "no wallpapers found";
                root.selectedIndex = Math.min(root.selectedIndex, root.images.length - 1);
            }
            catch(e) { root.images = []; root.status = "could not read directory"; }
        } }
    }
    Process {
        id: applyProc
        onExited: code => {
            root.status = code === 0 ? "wallpaper changed" : code === 2 ? "wallpaper changed; theme update failed" : "could not set wallpaper";
            if (code === 0 || code === 2) {
                Theme.currentWallpaper = root.applyingPath;
                Theme.saveAppearance();
            }
        }
    }

    MouseArea { anchors.fill: parent; onClicked: root.close() }
    PanelCard {
        id: card
        output: root.screen
        islandId: "wallpaper"
        section: "launcher"
        x: island ? islandX : Math.round((parent.width - width) / 2)
        y: island ? islandY : Math.round((parent.height - height) / 2)
        width: Math.min(parent.width - 24, 760)
        height: Math.min(parent.height - (island ? Theme.barHeight + 16 : 24), 640)
        onExitFinished: root.dismissed()
        function handleKey(event) {
            switch (Keybindings.action("Wallpaper",event)) {
            case "close": if (search.text) search.clear(); else root.close(); break;
            case "up": root.move(-Theme.wallpaperColumns); break;
            case "down": root.move(Theme.wallpaperColumns); break;
            case "left": root.move(-1); break;
            case "right": root.move(1); break;
            case "apply": root.applySelected(); break;
            }
        }
        Keys.onPressed: event => handleKey(event)
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: mouse => mouse.accepted = true }
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 8
            ConsoleHeader { section: "launcher"; panelId: "wallpaper"; title: "󰸉  wallpaper"; onDismissed: root.close() }
            TextInput {
                id: search
                Layout.fillWidth: true
                color: Theme.textOnSurface
                font.family: Theme.monoFamily
                font.pixelSize: Theme.fontSizeFor("launcher")
                focus: true
                selectByMouse: true
                onTextChanged: { root.query = text; root.selectedIndex = 0; grid.positionViewAtIndex(0, GridView.Beginning); }
                Keys.onPressed: event => card.handleKey(event)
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
            DashRule {}
            GridView {
                id: grid
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                flow: Theme.wallpaperLayout === "row" ? GridView.FlowTopToBottom : GridView.FlowLeftToRight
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
                            source: root.thumbUrls[modelData.path] || modelData.url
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
                            else { root.selectedIndex = index; search.forceActiveFocus(); }
                        }
                    }
                }
                DashMono { anchors.centerIn: parent; visible: !grid.count; text: root.status || "no wallpapers found" }
            }
            DashRule {}
            RowLayout {
                DashMono { Layout.fillWidth: true; text: root.status || ""; color: Theme.textOnSurfaceVariant }
                DashCommand { text: "apply"; enabled: root.filteredImages.length > 0; onTriggered: root.applySelected() }
            }
        }
    }
}
