import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import "../services"

PanelWindow {
    id: root

    property bool open: false
    property bool closing: false
    property real animOpacity: 0.0
    property real animScale: 0.96
    property string query: ""
    property int selectedIndex: 0
    property string activeMode: "apps"
    property var windowEntries: []
    property bool windowsLoaded: false
    property string calcResult: ""
    property string calcError: ""
    property bool calcPending: false
    property string trResult: ""
    property string trError: ""
    property bool trPending: false

    readonly property int rowHeight: Theme.launcherRowHeight
    readonly property int rowGap: Theme.launcherRowGap
    // Reserve all non-list content before fitting whole rows on this output.
    readonly property real listSpace: height - Theme.barHeight - 2 * Theme.marginFor("launcher")
        - 2 * card.inset - 4 * content.spacing - searchRow.implicitHeight
        - tabs.implicitHeight - footer.implicitHeight - 9
    readonly property int maxVisibleRows: Math.max(1, Math.min(Theme.launcherRowCount,
        Math.floor((listSpace + rowGap) / (rowHeight + rowGap))))
    readonly property var modes: [
        { id: "apps", label: "󰀻  apps" },
        { id: "windows", label: "󰖲  windows" }
    ]
    readonly property int modeIndex: modes.findIndex(mode => mode.id === activeMode)

    screen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null

    anchors {
        top: true
        left: true
        right: true
        bottom: true
    }

    // Keep the layer surface mapped permanently so opening never pays Wayland
    // surface creation latency; an empty mask makes it fully click-through.
    visible: true
    color: "transparent"
    mask: (root.open || root.closing) ? null : closedMask

    Region {
        id: closedMask
    }

    WlrLayershell.namespace: "quickshell-launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore

    readonly property var appEntries: {
        const model = DesktopEntries.applications;
        const list = (model && model.values) ? model.values : (model || []);
        const result = [];
        for (let i = 0; i < list.length; i++) {
            const e = list[i];
            if (!e || e.noDisplay) continue;
            const name = e.name || e.id || "Application";
            const generic = e.genericName || "";
            result.push({
                kind: "app",
                entry: e,
                label: name,
                glyph: "",
                activate: "app",
                value: "",
                searchText: (name + " " + generic + " " + (e.id || "")).toLowerCase()
            });
        }
        result.sort((a, b) => a.label.localeCompare(b.label));
        return result;
    }

    readonly property var orderedApps: {
        const apps = root.appEntries;
        const pins = Theme.pinnedApps;
        if (!pins.length) return apps;
        const first = [];
        const rest = [];
        for (const app of apps) {
            const rank = pins.indexOf(app.entry.id);
            if (rank < 0) rest.push(app);
            else first[rank] = app;
        }
        return first.filter(Boolean).concat(rest);
    }

    function togglePin(index: int): void {
        const id = rows[index]?.entry?.id;
        if (!id) return;
        Theme.togglePin(id);
        selectedIndex = Math.max(0, rows.findIndex(row => row.entry?.id === id));
        listView.positionViewAtIndex(selectedIndex, ListView.Contain);
        searchInput.forceActiveFocus();
    }

    function fallbackGlyph(entry: var): string {
        const categories = entry?.categories || [];
        for (const category of categories) {
            switch (category) {
            case "AudioVideo": case "Audio": case "Video": return "󰎆";
            case "Network": return "󰖟";
            case "Office": return "󰈙";
            case "Development": return "󰅩";
            case "Settings": return "󰒓";
            case "Graphics": return "󰏘";
            case "Game": return "󰊴";
            case "System": return "󰆍";
            case "Utility": return "󰒋";
            }
        }
        return "󰣆";
    }

    function parseTranslate(rest: string): var {
        const m = rest.match(/^([a-zA-Z]{2,3})\s+(.+)$/);
        if (m) return { target: m[1].toLowerCase(), text: m[2] };
        return { target: "en", text: rest };
    }

    function hintRow(label: string, glyph: string): var {
        return {
            kind: "hint",
            label: label,
            glyph: glyph || "",
            activate: "",
            value: "",
            searchText: ""
        };
    }

    function filterApps(q: string): var {
        if (q.length === 0) return root.orderedApps;
        const lq = q.toLowerCase();
        const apps = root.orderedApps;
        const out = [];
        for (let j = 0; j < apps.length; j++) {
            if (apps[j].searchText.indexOf(lq) !== -1) out.push(apps[j]);
        }
        if (out.length === 0) out.push(root.hintRow("No results", "\uf00d"));
        return out;
    }

    function filterWindows(q: string): var {
        const entries = root.windowEntries;
        if (q.length === 0) {
            if (entries.length === 0) {
                return [root.hintRow(root.windowsLoaded ? "No open windows" : "Loading windows...", "\uf2d0")];
            }
            return entries;
        }
        const lq = q.toLowerCase();
        const out = [];
        for (let j = 0; j < entries.length; j++) {
            if (entries[j].searchText.indexOf(lq) !== -1) out.push(entries[j]);
        }
        if (out.length === 0) out.push(root.hintRow("No results", "\uf00d"));
        return out;
    }

    function setWindowList(textData: string): void {
        try {
            const data = JSON.parse(textData);
            const clients = data && Array.isArray(data.clients) ? data.clients : [];
            const out = [];
            for (let i = 0; i < clients.length; i++) {
                const c = clients[i];
                if (!c) continue;
                const id = Number(c.id);
                if (isNaN(id)) continue;
                const appid = c.appid || c.app_id || "unknown";
                const title = String(c.title || "").trim();
                const tags = Array.isArray(c.tags) ? c.tags.join(",") : "";
                const label = title.length > 0
                    ? (appid + " [" + id + "] · " + title)
                    : (appid + " [" + id + "]");
                out.push({
                    kind: "window",
                    label: label,
                    glyph: "\uf2d0",
                    activate: "window",
                    value: String(id),
                    searchText: (label + " " + appid + " " + title + " " + id + " " + tags).toLowerCase()
                });
            }
            root.windowEntries = out;
            root.windowsLoaded = true;
        } catch (_) {
            root.windowsLoaded = true;
        }
    }

    readonly property var rows: {
        const q = root.query.trim();

        if (root.activeMode === "windows") return root.filterWindows(q);

        if (q.startsWith("=")) {
            const expr = q.slice(1).trim();
            if (expr.length === 0) {
                return [root.hintRow("Type an expression, e.g. = 2+2", "\uf1ce")];
            }
            const label = root.calcError.length > 0
                ? root.calcError
                : (root.calcPending ? "…" : (root.calcResult.length > 0 ? root.calcResult : "…"));
            return [{
                kind: "result",
                label: label,
                glyph: "󰃬",
                activate: root.calcResult.length > 0 ? "copy" : "",
                value: root.calcResult,
                searchText: ""
            }];
        }

        if (q === "tr" || q.startsWith("tr ")) {
            const rest = q.slice(2).trim();
            if (rest.length === 0) {
                return [root.hintRow("tr <text>  or  tr <lang> <text>", "\uf02a")];
            }
            const parsed = root.parseTranslate(rest);
            const label = root.trError.length > 0
                ? root.trError
                : (root.trPending ? "…" : (root.trResult.length > 0 ? root.trResult : "…"));
            return [{
                kind: "result",
                label: label,
                glyph: "󰊿",
                activate: root.trResult.length > 0 ? "copy" : "",
                value: root.trResult,
                searchText: ""
            }];
        }

        return root.filterApps(q);
    }

    readonly property int visibleRowCount: Math.min(Math.max(rows.length, 1), maxVisibleRows)

    function setQuery(value: string): void {
        query = value;
        selectedIndex = 0;
        if (searchInput) {
            searchInput.text = value;
            searchInput.cursorPosition = value.length;
            searchInput.forceActiveFocus();
        }
    }

    function refreshWindows(): void {
        if (windowsProc.running) return;
        windowsProc.running = true;
    }

    function clearSearch(): void {
        query = "";
        selectedIndex = 0;
        if (searchInput) {
            if (searchInput.text.length > 0) searchInput.text = "";
            searchInput.cursorPosition = 0;
            searchInput.forceActiveFocus();
        }
    }

    function setMode(id: string): void {
        if (root.activeMode === id) {
            if (searchInput) searchInput.forceActiveFocus();
            return;
        }
        root.activeMode = id;
        root.clearSearch();
        if (id === "windows") root.refreshWindows();
        if (listView) listView.contentY = 0;
    }

    function cycleMode(delta: int): void {
        const modes = root.modes;
        let idx = 0;
        for (let i = 0; i < modes.length; i++) {
            if (modes[i].id === root.activeMode) { idx = i; break; }
        }
        idx = (idx + delta + modes.length) % modes.length;
        root.setMode(modes[idx].id);
    }

    function openMode(id: string): void {
        if (!open) openMenu();
        setMode(id === "windows" ? id : "apps");
    }

    function openMenu(): void {
        if (open) return;
        closing = false;
        closeAnim.stop();
        if (activeMode !== "apps") activeMode = "apps";
        query = "";
        calcResult = "";
        calcError = "";
        calcPending = false;
        trResult = "";
        trError = "";
        trPending = false;
        calcTimer.stop();
        trTimer.stop();
        selectedIndex = 0;
        if (searchInput) searchInput.text = "";
        // Fast, subtle reveal: the surface is already mapped, so avoid a long fade.
        animOpacity = 0.35;
        animScale = 0.985;
        open = true;
        enterAnim.restart();
        if (searchInput) searchInput.forceActiveFocus();
    }

    function close(): void {
        if (!open) return;
        open = false;
        closing = true;
        closeAnim.restart();
    }

    function toggle(): void {
        if (open) close();
        else openMenu();
    }

    function moveSelection(delta: int): void {
        if (rows.length === 0) return;
        let next = selectedIndex + delta;
        if (next < 0) next = rows.length - 1;
        if (next >= rows.length) next = 0;
        selectedIndex = next;
    }

    function activateSelection(): void {
        const row = rows[selectedIndex];
        if (!row) return;
        if (row.activate === "app") {
            close();
            if (row.entry) {
                try { row.entry.execute(); }
                catch (_) {
                    if (row.entry.command && row.entry.command.length > 0)
                        Quickshell.execDetached(row.entry.command);
                }
            }
            return;
        }
        if (row.activate === "copy") {
            if (row.value && row.value.length > 0)
                Quickshell.execDetached(["wl-copy", row.value]);
            close();
            return;
        }
        if (row.activate === "window") {
            close();
            if (row.value && row.value.length > 0)
                Quickshell.execDetached(["mmsg", "dispatch", "focusid", "client," + row.value]);
            return;
        }
    }

    function runCalc(): void {
        const expr = root.query.trim().slice(1).trim();
        if (expr.length === 0) return;
        root.calcPending = true;
        root.calcError = "";
        calcProc.command = ["qalc", "-t", expr];
        calcProc.running = true;
    }

    function runTranslate(): void {
        const rest = root.query.trim().slice(2).trim();
        if (rest.length === 0) return;
        const parsed = root.parseTranslate(rest);
        if (parsed.text.length === 0) return;
        root.trPending = true;
        root.trError = "";
        const url = "https://translate.googleapis.com/translate_a/single?client=gtx&sl=auto&tl="
            + encodeURIComponent(parsed.target)
            + "&dt=t&q=" + encodeURIComponent(parsed.text);
        trProc.command = ["curl", "-sS", "--max-time", "6", url];
        trProc.running = true;
    }

    onQueryChanged: {
        selectedIndex = 0;
        const q = query.trim();
        if (q.startsWith("=")) {
            const expr = q.slice(1).trim();
            calcResult = "";
            calcError = "";
            trResult = "";
            trError = "";
            trPending = false;
            trTimer.stop();
            if (expr.length > 0) {
                calcPending = true;
                calcTimer.restart();
            } else {
                calcPending = false;
                calcTimer.stop();
            }
        } else if (q === "tr" || q.startsWith("tr ")) {
            const rest = q.slice(2).trim();
            trResult = "";
            trError = "";
            calcResult = "";
            calcError = "";
            calcPending = false;
            calcTimer.stop();
            if (rest.length > 0) {
                trPending = true;
                trTimer.restart();
            } else {
                trPending = false;
                trTimer.stop();
            }
        } else {
            calcTimer.stop();
            trTimer.stop();
            calcPending = false;
            trPending = false;
            calcResult = "";
            trResult = "";
            calcError = "";
            trError = "";
        }
    }

    ParallelAnimation {
        id: enterAnim
        NumberAnimation {
            target: root
            property: "animOpacity"
            from: 0.35
            to: 1.0
            duration: Theme.animationMs(70, "launcher")
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: root
            property: "animScale"
            from: 0.985
            to: 1.0
            duration: Theme.animationMs(85, "launcher")
            easing.type: Easing.OutCubic
        }
    }

    ParallelAnimation {
        id: closeAnim
        NumberAnimation {
            target: root
            property: "animOpacity"
            to: 0.0
            duration: Theme.animationMs(70, "launcher")
            easing.type: Easing.InQuad
        }
        NumberAnimation {
            target: root
            property: "animScale"
            to: 0.985
            duration: Theme.animationMs(70, "launcher")
            easing.type: Easing.InQuad
        }
        onFinished: root.closing = false
    }

    onOpenChanged: {
        if (open) {
            if (searchInput) {
                searchInput.text = "";
                searchInput.forceActiveFocus();
            }
        }
    }

    onSelectedIndexChanged: {
        if (selectedIndex >= 0 && selectedIndex < listView.count)
            listView.positionViewAtIndex(selectedIndex, ListView.Contain);
    }

    onRowsChanged: {
        if (selectedIndex >= rows.length)
            selectedIndex = Math.max(0, rows.length - 1);
    }

    Timer {
        id: calcTimer
        interval: 140
        repeat: false
        onTriggered: root.runCalc()
    }

    Timer {
        id: trTimer
        interval: 260
        repeat: false
        onTriggered: root.runTranslate()
    }

    Process {
        id: calcProc
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                if (!root.calcPending) return;
                root.calcPending = false;
                const out = text.trim();
                if (out.length === 0) root.calcError = "Invalid expression";
                else root.calcResult = out;
            }
        }
        onExited: (exitCode, exitStatus) => {
            if (root.calcPending && exitCode !== 0) {
                root.calcPending = false;
                root.calcError = "Invalid expression";
            }
        }
    }

    Process {
        id: trProc
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                if (!root.trPending) return;
                root.trPending = false;
                try {
                    const data = JSON.parse(text);
                    let result = "";
                    if (data && data[0] && data[0].length) {
                        for (let i = 0; i < data[0].length; i++) {
                            if (data[0][i] && typeof data[0][i][0] === "string")
                                result += data[0][i][0];
                        }
                    }
                    if (result.length > 0) root.trResult = result;
                    else root.trError = "Translation failed";
                } catch (_) {
                    root.trError = "Translation failed";
                }
            }
        }
        onExited: (exitCode, exitStatus) => {
            if (root.trPending && exitCode !== 0) {
                root.trPending = false;
                root.trError = "Translation failed";
            }
        }
    }

    Process {
        id: windowsProc
        command: ["mmsg", "get", "all-clients"]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: root.setWindowList(text)
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) root.windowsLoaded = true;
        }
    }

    // Click outside to dismiss
    MouseArea {
        anchors.fill: parent
        onClicked: root.close()
    }

    Rectangle {
        id: card

        x: Theme.panelOffset(parent.width - width, Theme.layout.launcherX || 0, Theme.marginFor("launcher"))
        readonly property int edge: Theme.layout.launcherY || 0
        y: Theme.panelOffset(parent.height - height, edge, Theme.marginFor("launcher")
            + (edge === (Theme.bottomBar ? 2 : 1) ? Theme.barHeight : 0))
        width: Math.min(parent.width - 24, Theme.launcherWidth)
        readonly property int inset: Math.max(2, Theme.paddingFor("launcher") * 2)
        height: content.implicitHeight + inset * 2
        Behavior on height {
            enabled: Theme.layout.launcherHeightAnimation !== 1
            NumberAnimation {
                duration: Theme.animationMs(110, "launcher")
                easing.type: Easing.OutCubic
            }
        }
        radius: Theme.radiusFor("launcher") * 1.5
        color: Theme.backgroundFor("launcher", Theme.surface)
        opacity: root.animOpacity
        scale: root.animScale
        transformOrigin: Item.Center
        border.width: 1
        border.color: Theme.backgroundFor("launcher", Theme.outlineVariant)

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onClicked: mouse => mouse.accepted = true
            onWheel: wheel => wheel.accepted = true
        }

        ColumnLayout {
            id: content

            anchors.fill: parent
            anchors.margins: card.inset
            spacing: Theme.spacingFor("launcher")

            RowLayout {
                id: searchRow
                Layout.fillWidth: true
                spacing: 10
                DashMono {
                    section: "launcher"
                    text: ">"
                    color: Theme.primary
                    font.bold: true
                }
                TextInput {
                    id: searchInput
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.max(30, font.pixelSize + 10)
                    verticalAlignment: TextInput.AlignVCenter
                    focus: true
                    color: Theme.textOnSurface
                    selectionColor: Theme.primary
                    selectedTextColor: Theme.textOnPrimary
                    font.family: Theme.overrideFor("launcher").font || Theme.monoFamily
                    font.pixelSize: Theme.fontSizeFor("launcher")
                    clip: true
                    DashMono {
                        section: "launcher"
                        visible: !searchInput.text.length
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        text: "search " + root.activeMode
                        color: Theme.textOnSurfaceVariant
                    }
                    onTextEdited: root.query = text
                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_P && event.modifiers === Qt.ControlModifier && root.activeMode === "apps") {
                            if (!event.isAutoRepeat) root.togglePin(root.selectedIndex);
                            event.accepted = true;
                        }
                    }
                    Keys.onEscapePressed: root.close()
                    Keys.onTabPressed: root.cycleMode(1)
                    Keys.onBacktabPressed: root.cycleMode(-1)
                    Keys.onUpPressed: root.moveSelection(-1)
                    Keys.onDownPressed: root.moveSelection(1)
                    Keys.onReturnPressed: root.activateSelection()
                    Keys.onEnterPressed: root.activateSelection()
                }
                DashCommand {
                    section: "launcher"
                    text: card.width < 460 ? "[esc]" : "[esc] close"
                    onTriggered: root.close()
                }
            }

            ChoiceStrip {
                id: tabs
                Layout.fillWidth: true
                section: "launcher"
                choices: root.modes.map(mode => mode.label)
                selected: root.modeIndex
                onPicked: index => root.setMode(root.modes[index].id)
            }

            ListView {
                id: listView
                Layout.fillWidth: true
                spacing: root.rowGap
                Layout.preferredHeight: root.visibleRowCount * root.rowHeight + (root.visibleRowCount - 1) * spacing
                Behavior on Layout.preferredHeight {
                    NumberAnimation {
                        duration: Theme.animationMs(110, "launcher")
                        easing.type: Easing.OutCubic
                    }
                }
                model: root.rows
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                interactive: root.rows.length > root.maxVisibleRows

                delegate: Rectangle {
                    id: rowItem
                    required property var modelData
                    required property int index
                    readonly property string iconSource: {
                        const icon = modelData.entry?.icon;
                        if (!icon) return "";
                        return icon.startsWith("/") ? "file://" + icon : Quickshell.iconPath(icon, true);
                    }
                    readonly property bool pinnable: !!modelData.entry?.id
                    readonly property bool pinned: pinnable && Theme.pinnedApps.includes(modelData.entry.id)
                    readonly property bool selected: index === root.selectedIndex && !!modelData.activate
                    width: listView.width
                    height: root.rowHeight
                    color: selected ? Theme.primary : "transparent"
                    Behavior on color { ColorAnimation { duration: Theme.animationMs(85, "launcher") } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.launcherRowPadding
                        anchors.rightMargin: Theme.launcherRowPadding
                        spacing: Theme.launcherIconGap
                        IconImage {
                            visible: !!rowItem.iconSource
                            implicitSize: Theme.launcherIconSize
                            source: rowItem.iconSource || ""
                            asynchronous: true
                        }
                        Text {
                            visible: !rowItem.iconSource
                            Layout.preferredWidth: Theme.launcherIconSize
                            text: rowItem.modelData.glyph || root.fallbackGlyph(rowItem.modelData.entry)
                            font.family: Theme.monoFamily
                            font.pixelSize: Theme.launcherIconSize
                            horizontalAlignment: Text.AlignHCenter
                            color: rowItem.selected ? Theme.textOnPrimary : Theme.textOnSurfaceVariant
                        }
                        DashMono {
                            section: "launcher"
                            Layout.fillWidth: true
                            text: rowItem.modelData.label || ""
                            color: rowItem.selected ? Theme.textOnPrimary : Theme.textOnSurface
                        }
                        Text {
                            id: pin
                            visible: rowItem.pinned || rowItem.selected
                            Layout.preferredWidth: Math.max(26, Theme.launcherIconSize)
                            Layout.fillHeight: true
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            text: rowItem.pinnable ? (rowItem.pinned ? "󰐃" : "󰤱") : "󰌑"
                            font.family: Theme.monoFamily
                            font.pixelSize: Math.max(16, Theme.fontSizeFor("launcher"))
                            color: rowItem.selected ? Theme.textOnPrimary : Theme.primary
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        id: rowMouse
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        enabled: !!rowItem.modelData.activate
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPositionChanged: root.selectedIndex = rowItem.index
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton || (rowItem.pinnable && pin.visible && pin.contains(pin.mapFromItem(rowMouse, mouse.x, mouse.y)))) {
                                if (rowItem.pinnable) root.togglePin(rowItem.index);
                                return;
                            }
                            root.selectedIndex = rowItem.index;
                            root.activateSelection();
                        }
                    }
                }
            }
            DashRule {}
            RowLayout {
                id: footer
                Layout.fillWidth: true
                DashMono {
                    section: "launcher"
                    Layout.fillWidth: true
                    font.pixelSize: Theme.px("launcher", 11)
                    text: root.activeMode === "apps" ? "[tab] mode   [ctrl+p] pin / unpin" : "[tab] mode    [↑↓] select"
                    color: Theme.textOnSurfaceVariant
                }
                DashMono {
                    section: "launcher"
                    visible: !!root.rows[root.selectedIndex]?.activate
                    text: (root.selectedIndex + 1) + "/" + root.rows.length
                    color: Theme.primary
                }
            }
        }
    }
}
