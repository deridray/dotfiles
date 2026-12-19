import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"

Scope {
    id: tool
    signal dismissed()
    property bool selecting: false
    property int mode: 0
    readonly property bool windowMode: mode === 1
    property size captureSize: Qt.size(1, 1)
    property var clients: []
    property var output: null
    property string region
    property string result
    property bool temporary: false
    readonly property bool busy: clearFrame.running || save.running || freezeDelay.running || freeze.running
    property string frozenPath: ""
    property rect desktop
    property string crop: ""

    function discardFrame(): void {
        if (frozenPath) Quickshell.execDetached(["rm", "-f", "--", frozenPath]);
        frozenPath = "";
        crop = "";
    }

    function clearPreview(): void {
        appear.stop();
        disappear.stop();
        thumbnail.opacity = 0;
        timeout.stop();
        if (temporary && result) Quickshell.execDetached(["rm", "-f", "--", result]);
        result = "";
        temporary = false;
    }
    Component.onDestruction: {
        discardFrame();
        clearPreview();
    }

    function toggle(): void {
        if (busy) return;
        if (selecting) { dismissed(); return; }
        const hadPreview = !!result;
        clearPreview();
        mode = 0;
        if (Theme.screenshotFreeze && hadPreview) freezeDelay.start();
        else beginSelection();
    }

    Timer { id: freezeDelay; interval: 260; onTriggered: tool.beginSelection() }

    function beginSelection(): void {
        clients = [];
        lookup.running = true;
        if (!Theme.screenshotFreeze) {
            selecting = true;
            return;
        }
        desktop = desktopBounds();
        freeze.exec(["sh", "-c", `
            umask 077
            file=$(mktemp --suffix=.png "$1/qs-frame-XXXXXXXX") || exit 1
            trap 'rm -f -- "$file"' EXIT
            grim -l 0 "$file" || exit 1
            printf '%s' "$file"
            trap - EXIT
        `, "freeze", Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"]);
    }

    Process {
        id: freeze
        stdout: StdioCollector {}
        onExited: code => {
            if (code || !stdout.text) {
                Quickshell.execDetached(["notify-send", "Screenshot", "Could not freeze screen"]);
                tool.dismissed();
                return;
            }
            tool.frozenPath = stdout.text;
            tool.selecting = true;
        }
    }

    function desktopBounds(): rect {
        const output = Quickshell.screens[0];
        let left = output.x, top = output.y, right = left + output.width, bottom = top + output.height;
        for (const screen of Quickshell.screens) {
            left = Math.min(left, screen.x);
            top = Math.min(top, screen.y);
            right = Math.max(right, screen.x + screen.width);
            bottom = Math.max(bottom, screen.y + screen.height);
        }
        return Qt.rect(left, top, right - left, bottom - top);
    }

    function fullscreen(): void {
        if (busy || !Quickshell.screens.length) return;
        const hadPreview = !!result;
        clearPreview();
        output = Quickshell.screens[0];
        const bounds = desktopBounds();
        captureSize = Qt.size(bounds.width, bounds.height);
        discardFrame();
        region = "";
        if (selecting || hadPreview) {
            clearFrame.interval = hadPreview ? 260 : 55;
            clearFrame.start();
            selecting = false;
        } else startCapture();
    }

    function chooseMode(index: int): void {
        mode = index;
        if (windowMode && !lookup.running && !clients.length) lookup.running = true;
    }

    // Query once per opening. Pointer movement only checks cached rectangles.
    Process {
        id: lookup
        command: ["mmsg", "get", "all-clients"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const rank = c => (c.is_overlay ? 8 : 0) + (c.is_fullscreen ? 4 : 0)
                        + (c.is_floating ? 2 : 0) + (c.is_focused ? 1 : 0);
                    tool.clients = JSON.parse(text).clients
                        .filter(c => !c.is_minimized && c.width > 0 && c.height > 0)
                        .sort((a,b) => rank(b) - rank(a));
                } catch (_) { tool.clients = []; }
            }
        }
    }

    function capture(screen, box, frame): void {
        if (!selecting || box.width < 1 || box.height < 1) return;
        output = screen;
        captureSize = Qt.size(box.width, box.height);
        region = (screen.x + box.x) + "," + (screen.y + box.y) + " " + box.width + "x" + box.height;
        if (frozenPath) {
            // Convert logical monitor coordinates to pixels in grim's combined image.
            const sx = frame.sourceSize.width / desktop.width;
            const sy = frame.sourceSize.height / desktop.height;
            const x = screen.x + box.x - desktop.x;
            const y = screen.y + box.y - desktop.y;
            const left = Math.max(0, Math.round(x * sx));
            const top = Math.max(0, Math.round(y * sy));
            const w = Math.min(frame.sourceSize.width, Math.round((x + box.width) * sx)) - left;
            const h = Math.min(frame.sourceSize.height, Math.round((y + box.height) * sy)) - top;
            if (w < 1 || h < 1) return;
            crop = w + "x" + h + "+" + left + "+" + top;
            selecting = false;
            startCapture();
            return;
        }
        clearFrame.interval = 55;
        clearFrame.start();
        selecting = false;
    }

    Timer { id: clearFrame; onTriggered: tool.startCapture() }

    function startCapture(): void {
        const homeDir = Quickshell.env("HOME");
        const dir = Theme.screenshotDirectory;
        const folder = dir === "~" ? homeDir : dir.startsWith("/") ? dir : homeDir + "/" + dir.replace(/^~\//, "");
        const kind = !region ? "fullscreen" : windowMode ? "window" : "area";
        const action = region ? Theme.screenshotAction : Theme.fullscreenAction;
        const stem = Theme.screenshotName(Theme.screenshotFormat, kind).slice(0, -4);
        temporary = action === 2;
        // Keep paths as positional arguments. Reserve each filename without overwriting earlier shots.
        save.exec(["sh", "-c", `
            umask 077
            tmp=$(mktemp --suffix=.png "$5/qs-shot-XXXXXXXX") || exit 1
            trap 'rm -f -- "$tmp"' EXIT
            if [ -n "$6" ]; then
                magick "$6" -crop "$7" +repage -define png:compression-level=2 "$tmp" || exit 1
            elif [ -n "$1" ]; then
                grim -l 2 -g "$1" "$tmp" || exit 1
            else
                grim -l 2 "$tmp" || exit 1
            fi
            status=0
            if [ "$4" != 1 ]; then
                wl-copy --type image/png < "$tmp" >/dev/null || status=2
            fi
            if [ "$4" != 2 ] && mkdir -p -- "$2"; then
                file="$2/$3.png"
                n=0
                while [ -e "$file" ] || [ -L "$file" ]; do
                    n=$((n+1))
                    file="$2/$3-$n.png"
                done
                if (set -C; cat "$tmp" > "$file"); then
                    printf '%s' "$file"
                    exit "$status"
                fi
            fi
            if [ "$4" != 2 ]; then status=$((status+4)); fi
            printf '%s' "$tmp"
            trap - EXIT
            exit "$status"
        `, "screenshot", region, folder, stem, String(action), Quickshell.env("XDG_RUNTIME_DIR") || "/tmp", frozenPath, crop]);
    }

    Process {
        id: save
        stdout: StdioCollector {}
        onExited: code => {
            tool.discardFrame();
            if (!stdout.text || ![0, 2, 4, 6].includes(code)) {
                Quickshell.execDetached(["notify-send", "Screenshot", "Capture failed"]);
                tool.dismissed();
                return;
            }
            if (code) {
                const reason = code === 2 ? "Clipboard copy failed" : code === 4 ? "Could not save file" : "Could not copy or save";
                Quickshell.execDetached(["notify-send", "Screenshot", reason]);
            }
            if (code >= 4) tool.temporary = true;
            tool.result = stdout.text;
            timeout.restart();
        }
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: overlay
            required property var modelData
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "selection"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: tool.selecting ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            color: "transparent"
            visible: (tool.selecting && (!tool.frozenPath || frame.status === Image.Ready)) || (clearFrame.running && clearFrame.interval === 55)

            readonly property var candidates: {
                const tags = MangoService.tagsForScreen(modelData.name).filter(t => t.is_active).map(t => t.index);
                return tool.clients.filter(c => c.monitor === modelData.name &&
                    (c.is_global || c.is_overlay || !tags.length || !c.tags?.length || c.tags.some(t => tags.includes(t))));
            }

            Item {
                id: canvas
                anchors.fill: parent
                visible: tool.selecting
                focus: true
                Keys.onPressed: event => {
                    switch (Keybindings.action("Screenshot",event)) {
                    case "close": tool.dismissed(); break;
                    case "switchMode": tool.chooseMode(tool.windowMode ? 0 : 1); break;
                    case "area": tool.chooseMode(0); break;
                    case "window": tool.chooseMode(1); break;
                    }
                }

                Image {
                    id: frame
                    source: tool.frozenPath ? "file://" + tool.frozenPath.split("/").map(encodeURIComponent).join("/") : ""
                    asynchronous: true
                    cache: false
                    x: tool.desktop.x - overlay.modelData.x
                    y: tool.desktop.y - overlay.modelData.y
                    width: tool.desktop.width
                    height: tool.desktop.height
                    onStatusChanged: if (status === Image.Error) {
                        Quickshell.execDetached(["notify-send", "Screenshot", "Could not display frozen frame"]);
                        tool.dismissed();
                    }
                }

                MouseArea {
                    id: pointer
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: tool.mode !== 0 ? Qt.PointingHandCursor : Qt.CrossCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    property point origin
                    property bool dragging: false
                    function boxAt(mx, my) {
                        const x = Math.max(0, Math.min(width, Math.round(mx)));
                        const y = Math.max(0, Math.min(height, Math.round(my)));
                        if (!tool.windowMode)
                            return dragging ? Qt.rect(Math.min(origin.x,x), Math.min(origin.y,y),
                                Math.abs(x-origin.x), Math.abs(y-origin.y)) : Qt.rect(0,0,0,0);
                        for (const c of overlay.candidates) {
                            const left = c.x - overlay.modelData.x;
                            const top = c.y - overlay.modelData.y;
                            if (x >= left && x < left+c.width && y >= top && y < top+c.height)
                                return Qt.rect(left, top, c.width, c.height);
                        }
                        return Qt.rect(0,0,0,0);
                    }
                    readonly property rect box: dragging || (tool.windowMode && containsMouse)
                        ? boxAt(mouseX, mouseY) : Qt.rect(0,0,0,0)
                    onPressed: mouse => {
                        if (mouse.button === Qt.RightButton) { tool.dismissed(); return; }
                        origin = Qt.point(Math.round(mouse.x), Math.round(mouse.y));
                        dragging = true;
                    }
                    onCanceled: dragging = false
                    onReleased: mouse => {
                        if (!dragging) return;
                        const selection = boxAt(mouse.x, mouse.y);
                        dragging = false;
                        tool.capture(overlay.modelData, selection, frame);
                    }
                }

                // Leave the selected pixels undimmed.
                Item {
                    id: highlight
                    anchors.fill: parent
                    clip: true
                    readonly property rect targetBox: pointer.box
                    property rect displayed: Qt.rect(0, 0, 0, 0)
                    readonly property rect box: tool.mode === 0 ? targetBox : displayed
                    onTargetBoxChanged: {
                        gap.stop();
                        if (tool.mode === 0 || !tool.selecting) {
                            move.stop();
                            displayed = Qt.rect(0, 0, 0, 0);
                        } else if (!targetBox.width || !targetBox.height) {
                            // Keep the last position briefly across gaps between tiled windows.
                            gap.start();
                        } else if (!displayed.width || !displayed.height) {
                            displayed = targetBox;
                        } else {
                            move.stop();
                            move.from = displayed;
                            move.to = targetBox;
                            move.start();
                        }
                    }
                    Timer {
                        id: gap
                        interval: 90
                        onTriggered: {
                            move.stop();
                            highlight.displayed = Qt.rect(0, 0, 0, 0);
                        }
                    }
                    PropertyAnimation {
                        id: move
                        target: highlight
                        property: "displayed"
                        duration: Theme.animationMs(115, "screenshot")
                        easing.type: Easing.OutCubic
                    }
                    readonly property color shade: "#55000000"
                    Rectangle { width: parent.width; height: parent.box.y; color: parent.shade }
                    Rectangle { y: parent.box.y + parent.box.height; width: parent.width; height: parent.height-y; color: parent.shade }
                    Rectangle { y: parent.box.y; width: parent.box.x; height: parent.box.height; color: parent.shade }
                    Rectangle { x: parent.box.x + parent.box.width; y: parent.box.y; width: parent.width-x; height: parent.box.height; color: parent.shade }
                    Rectangle {
                        x: parent.box.x; y: parent.box.y
                        width: parent.box.width; height: parent.box.height
                        color: "transparent"
                        border.width: 2
                        border.color: Theme.primary
                    }
                }

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 14
                    visible: Theme.headerVisible("screenshot") && !pointer.dragging
                    width: Math.max(210, Theme.fontSizeFor("launcher") * 15)
                    height: modes.implicitHeight + 8
                    radius: Theme.radiusFor("launcher")
                    color: Theme.surface
                    border.color: Theme.outlineVariant
                    MouseArea { anchors.fill: parent }
                    ChoiceStrip {
                        id: modes
                        anchors.fill: parent
                        anchors.margins: 4
                        section: "launcher"
                        choices: ["area", "window"]
                        selected: tool.mode
                        onPicked: index => tool.chooseMode(index)
                    }
                }
                DashMono {
                    anchors.centerIn: parent
                    visible: tool.windowMode && !lookup.running && !overlay.candidates.length
                    text: "no windows found · select area"
                    color: "white"
                }
            }
        }
    }

    function hidePreview(): void {
        if (!result || disappear.running) return;
        timeout.stop();
        appear.stop();
        disappear.start();
    }

    Timer { id: timeout; interval: 4000; onTriggered: tool.hidePreview() }
    NumberAnimation {
        id: appear
        target: thumbnail
        property: "opacity"
        to: 1
        duration: Theme.animationMs(190, "screenshot")
        easing.type: Easing.OutCubic
    }
    NumberAnimation {
        id: disappear
        target: thumbnail
        property: "opacity"
        to: 0
        duration: Theme.animationMs(140, "screenshot")
        easing.type: Easing.InCubic
        onFinished: tool.dismissed()
    }
    PanelWindow {
        id: preview
        screen: tool.output
        visible: !!tool.result
        anchors { right: true; bottom: true }
        margins { right: 16; bottom: 16 + (Theme.bottomBar ? Theme.barHeight : 0) }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "quickshell-shot-preview"
        color: "transparent"
        readonly property real fit: Math.min(1, 320 / tool.captureSize.width, 240 / tool.captureSize.height)
        implicitWidth: Math.max(1, Math.round(tool.captureSize.width * fit))
        implicitHeight: Math.max(1, Math.round(tool.captureSize.height * fit))
        Image {
            id: thumbnail
            anchors.fill: parent
            opacity: 0
            transform: Translate { x: (1 - thumbnail.opacity) * Math.min(24, thumbnail.width * 0.15) }
            onStatusChanged: {
                if (status === Image.Ready && tool.result && !disappear.running)
                    appear.restart();
            }
            source: tool.result ? "file://" + tool.result.split("/").map(part => encodeURIComponent(part)).join("/") : ""
            asynchronous: true
            cache: false
            sourceSize: Qt.size(preview.implicitWidth * 2, preview.implicitHeight * 2)
            fillMode: Image.Stretch
            Rectangle {
                anchors.fill: parent
                color: "transparent"
                border.width: 1
                border.color: Theme.primary
            }
            MouseArea {
                anchors.fill: parent
                enabled: thumbnail.status === Image.Ready && !disappear.running
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onEntered: timeout.stop()
                onExited: if (tool.result && !disappear.running) timeout.restart()
                onClicked: mouse => {
                    if (mouse.button === Qt.LeftButton && !tool.temporary) Quickshell.execDetached(["xdg-open", tool.result]);
                    tool.hidePreview();
                }
            }
        }
    }
}
