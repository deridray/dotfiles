import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls
import "../services"
import "../components"
import "." as Panels

Item {
    id: browser
    required property bool active
    signal dismissed()
    property var route: ({p:0, t:0})
    readonly property int pageIndex: route.p
    readonly property int tabIndex: route.t
    readonly property bool compact: width < 810
    property bool menuOpen: false
    readonly property var current: pages[pageIndex]
    readonly property string query: search.text.trim().toLowerCase().replace(/\bkey ?binds?\b/g, "keybindings")
    // Each tab is a search destination. Keep the IPC names independent of labels.
    readonly property var pages: [
        {group:"Desktop", id:"global", icon:"󰏘", title:"Appearance", tabs:[
            ["Theme", themePage, "general global default font weight size spacing margin padding opacity rounding corners typography animation speed motion"],
            ["Interface", interfacePage, "settings position close button icon text header tray menu reset layout overrides elements"],
            ["Settings style", settingsStyle, styleTerms], ["Tray menu", trayStyle, styleTerms]]},
        {group:"Desktop", id:"displays", icon:"", title:"Displays", tabs:[
            ["Displays", displaysPage, "mango monitors resolution refresh rate hz position layout rotation orientation scale vrr adaptive sync"]]},
        {group:"Desktop", id:"wallpaper", icon:"󰸉", title:"Wallpaper", tabs:[
            ["Picker", wallpaperPage, "directory folder library grid row columns preview size header"]]},
        {group:"Desktop", id:"bar", icon:"󰍜", title:"Bar", tabs:[
            ["Layout", barPage, "position edge height islands center only single line top bottom"],
            ["Behavior", behaviorPage, "dynamic island exclude panels keep bar visible hover dashboard notifications pop-ups control center launcher clipboard power menu recorder wallpaper settings tray polkit authentication flyout placement origin"],
            ["Workspaces", workspacesPage, "dots icons numbers labels spacing gap windows"],
            ["Modules", barModulesPage, "add hide remove left center right drag reorder reset clock time date format icon media player network battery language bluetooth tray volume cpu ram gpu visualizer"],
            ["Style", barStyle, styleTerms]]},
        {group:"Panels", id:"launcher", icon:"󰀻", title:"Launcher", tabs:[
            ["Window", launcherPage, "position alignment width rows size compact wide layout header emoji tabs"],
            ["Results", resultsPage, "apps spacing icons padding margins gap height"],
            ["Clipboard", clipboardPage, "image preview size history header"], ["Style", launcherStyle, styleTerms]]},
        {group:"Panels", id:"dashboard", icon:"󰕮", title:"Dashboard", tabs:[
            ["Widgets", dashboardPage, "cpu memory ram gpu meters date time volume brightness gamma power profile quick actions icons only labels visualizer desktop audio silence hide silent media player position"],
            ["Style", dashboardStyle, styleTerms]]},
        {group:"Panels", id:"controlCenter", icon:"", title:"Control center", tabs:[
            ["Navigation", controlPage, "network audio power bluetooth tabs buttons hide header reorder icons labels"],
            ["Style", controlsStyle, styleTerms]]},
        {group:"Panels", id:"notifications", icon:"󰂚", title:"Notifications", tabs:[
            ["Pop-ups", toastPage, "toast alignment position app time header"], ["Center", inboxPage, "header history " + styleTerms],
            ["Pop-up style", toastStyle, styleTerms]]},
        {group:"Panels", id:"flyout", icon:"󰕾", title:"Status flyouts", tabs:[
            ["Behavior", flyoutPage, "volume brightness caps lock language position alignment slide fade animation"],
            ["Style", flyoutStyle, styleTerms]]},
        {group:"System", id:"power", icon:"", title:"Power", tabs:[
            ["Idle & lid", powerPage, "battery charging screen off lock sleep suspend shutdown inactivity timer caffeine laptop"],
            ["Power menu", powerMenuPage, "session position buttons text icons alignment layout header"], ["Menu style", powerStyle, styleTerms]]},
        {group:"System", id:"lock", icon:"󰌾", title:"Lock screen", tabs:[
            ["Content", lockPage, "username clock position size widgets animations battery track media stats box outline password typing keyboard layout caps lock date zoom"],
            ["Background", backdropPage, "blur wallpaper solid dark shade overlay"], ["Style", lockStyle, styleTerms]]},
        {group:"System", id:"screenshots", icon:"󰄀", title:"Screenshots", tabs:[
            ["Capture", screenshotsPage, "freeze selection toolbar print screen area window copy clipboard actions"],
            ["Files", filesPage, "folder directory path name format save"]]},
        {group:"System", id:"recorder", icon:"", title:"Recorder", tabs:[
            ["Capture", recorderCapture, "source screen region portal fps cursor camera monitor"],
            ["Audio", recorderAudio, "application app sound mic microphone devices audio tracks"],
            ["Video", recorderVideo, "gpu codec bitrate encoder frames quality hdr"],
            ["Replay", recorderReplay, "buffer duration storage instant replay clips"],
            ["Files", recorderFiles, "directory folder separate recordings replays path mp4 mkv metadata"],
            ["Advanced", recorderAdvanced, "streaming ffmpeg plugins scripts hardware support"]]},
        {group:"System", id:"keybindings", icon:"󰌌", title:"Shortcuts", tabs:[
            ["Desktop", desktopKeys, "keybindings hotkeys global mango keyboard super"],
            ["Recorder", recorderKeys, "shadowplay capture video replay clip alt z keyboard keybindings microphone fps broadcast"],
            ["Panels", panelKeys, "keybindings keyboard launcher clipboard clear history emoji pin settings screenshot wallpaper power notifications dashboard control center tray"]]},
        {group:"System", id:"mango", icon:"󰖲", title:"MangoWM", tabs:[
            ["Windows", windowsPage, "compositor radius rounding sync focused opacity borders"],
            ["Effects", effectsPage, "layer blur shadows animation duration open close"],
            ["Rules", rulesPage, "window rules app_id toml"]]}
    ]
    readonly property string styleTerms: "appearance overrides font size weight opacity rounding padding spacing margins animation speed"
    readonly property var results: {
        const out = [];
        const words = query.split(/\s+/);
        pages.forEach((page, p) => {
            if (!query) {
                out.push({p, t:0, heading: p === 0 || page.group !== pages[p-1].group ? page.group : ""});
                return;
            }
            page.tabs.forEach((tab, t) => {
                const haystack = [page.title, tab[0], tab[2]].join(" ").toLowerCase();
                if (words.every(w => haystack.includes(w))) out.push({p,t,heading:""});
            });
        });
        return out;
    }
    function prepare() {
        search.clear();
        menuOpen = false;
        flick.contentY = 0;
        forceActiveFocus();
        Qt.callLater(() => nav.positionViewAtIndex(pageIndex, ListView.Contain));
    }
    function navigate(id) {
        const alias = ({elements:"modules",layout:"bar",appearance:"global",shortcuts:"keybindings",lockScreen:"lock"})[id] || id;
        choose(Math.max(0, pages.findIndex(p => p.id === alias)), id === "elements" ? 1 : 0);
    }
    function choose(p, t) {
        forceActiveFocus();
        if (query && pages[p].id === "modules" && t === 1) {
            const match = Theme.barModuleCatalog.find(m =>
                query.split(/\s+/).some(word => word.length > 1 && (m.label.toLowerCase().includes(word) || m.id === word)));
            if (match) moduleId = match.id;
        }
        route = {p,t};
        menuOpen = false;
        search.clear();
        flick.contentY = 0;
        Qt.callLater(() => nav.positionViewAtIndex(pageIndex, ListView.Contain));
    }
    function findSettings() {
        menuOpen = true;
        Qt.callLater(() => {search.forceActiveFocus(); search.selectAll();});
    }
    Shortcut { sequence: "Ctrl+F"; enabled: browser.active && Keybindings.binding("Settings", "close") !== "Ctrl+F"; onActivated: browser.findSettings() }
    Keys.onEscapePressed: event => {
        if ((compact && menuOpen) || search.activeFocus || query) prepare();
        else event.accepted = false;
    }

    Rectangle {
        id: sidebar
        z: 3
        visible: !browser.compact || browser.menuOpen
        width: Math.min(parent.width, Math.max(220, Math.min(260, Theme.fontSizeFor("settings") * 14)))
        height: parent.height
        color: browser.compact ? Theme.surfaceLow : Theme.backgroundFor("settings", Theme.surfaceLow)
        radius: Theme.radiusFor("settings")
        MouseArea { anchors.fill: parent }
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 10
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: Math.max(40, search.implicitHeight + 14)
                radius: Math.min(12, Theme.radiusFor("settings"))
                color: Theme.surfaceContainer
                border.color: search.activeFocus ? Theme.primary : Theme.outlineVariant
                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 9
                    spacing: 9
                    DashMono { section:"settings"; text:""; color:Theme.primary }
                    TextInput {
                        id: search
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        verticalAlignment: TextInput.AlignVCenter
                        clip: true
                        selectByMouse: true
                        color: Theme.textOnSurface
                        font.family: Theme.monoFamily
                        font.pixelSize: Theme.fontSizeFor("settings")
                        DashMono {
                            anchors.fill: parent
                            visible: !search.text
                            section:"settings"
                            verticalAlignment: Text.AlignVCenter
                            color: Theme.textOnSurfaceVariant
                            text: "Search settings"
                            fontSizeMode: Text.HorizontalFit
                            minimumPixelSize: 10
                        }
                        onTextChanged: { nav.currentIndex = 0; nav.positionViewAtBeginning(); }
                        onActiveFocusChanged: if (activeFocus && !text) nav.currentIndex = browser.pageIndex
                        Keys.onDownPressed: nav.incrementCurrentIndex()
                        Keys.onUpPressed: nav.decrementCurrentIndex()
                        onAccepted: {
                            const match = browser.results[nav.currentIndex];
                            if (match) browser.choose(match.p,match.t);
                        }
                    }
                    DashCommand { section:"settings"; text:"×"; visible: !!search.text; onTriggered: search.clear() }
                }
            }
            ListView {
                id: nav
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 2
                boundsBehavior: Flickable.StopAtBounds
                model: browser.results
                Controls.ScrollBar.vertical: Controls.ScrollBar { width: 4 }
                delegate: Column {
                    required property int index
                    required property var modelData
                    width: nav.width - 5
                    DashMono {
                        section: "settings"
                        visible: !!modelData.heading
                        text: modelData.heading.toLowerCase()
                        color: Theme.primary
                        leftPadding: 10
                        topPadding: 10
                        bottomPadding: 5
                        font.pixelSize: Math.max(11, Theme.fontSizeFor("settings") - 2)
                    }
                    Panels.SettingsNavItem {
                        readonly property var page: browser.pages[modelData.p]
                        width: parent.width
                        icon: page.icon
                        label: page.title
                        detail: browser.query ? page.tabs[modelData.t][0] : ""
                        active: search.activeFocus ? nav.currentIndex === index : browser.pageIndex === modelData.p
                        onTriggered: browser.choose(modelData.p, modelData.t)
                    }
                }
                DashMono {
                    section:"settings"
                    visible: !nav.count
                    anchors.centerIn: parent
                    text: "No matches"
                    color: Theme.textOnSurfaceVariant
                }
            }
        }
    }
    MouseArea {
        anchors.fill: parent
        z: 2
        visible: browser.compact && browser.menuOpen
        onClicked: browser.prepare()
    }
    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: (browser.compact ? 0 : sidebar.width) + 24
        anchors.rightMargin: 24
        anchors.topMargin: 20
        anchors.bottomMargin: 16
        spacing: 12
        RowLayout {
            Layout.fillWidth: true
            visible: browser.compact || Theme.headerVisible("settings")
            DashCommand { section:"settings"; visible: browser.compact; text: "☰"; onTriggered: browser.menuOpen = true }
            DashMono {
                section: "settings"
                Layout.fillWidth: true
                text: browser.current.title
                font.bold: true
                font.pixelSize: Theme.fontSizeFor("settings") + 7
            }
            CloseCommand { visible: Theme.headerVisible("settings"); section: "settings"; Layout.alignment: Qt.AlignTop | Qt.AlignRight; onTriggered: browser.dismissed() }
        }
        ChoiceStrip {
            Layout.fillWidth: true
            visible: browser.current.tabs.length > 1
            choices: browser.current.tabs.map(tab => tab[0])
            selected: browser.tabIndex
            onPicked: i => browser.choose(browser.pageIndex,i)
        }
        Flickable {
            id: flick
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentWidth: width
            contentHeight: pageLoader.height + 16
            boundsBehavior: Flickable.StopAtBounds
            Controls.ScrollBar.vertical: Controls.ScrollBar { width: 5 }
            Loader {
                id: pageLoader
                width: Math.max(0, flick.width - 14)
                active: browser.active
                sourceComponent: browser.pages[browser.route.p].tabs[browser.route.t][1]
                onLoaded: { flick.contentY = 0; fade.restart(); }
                NumberAnimation {
                    id: fade
                    target: pageLoader
                    property: "opacity"
                    from: 0.45; to: 1
                    duration: Theme.animationMs(120, "settings")
                }
            }
        }
    }

    Component { id: recorderCapture; Panels.RecorderSettings { tab: "capture" } }
    Component { id: recorderAudio; Panels.RecorderSettings { tab: "audio" } }
    Component { id: recorderVideo; Panels.RecorderSettings { tab: "video" } }
    Component { id: recorderReplay; Panels.RecorderSettings { tab: "replay" } }
    Component { id: recorderFiles; Panels.RecorderSettings { tab: "files" } }
    Component { id: recorderAdvanced; Panels.RecorderSettings { tab: "advanced" } }
    Component { id: displaysPage; Panels.DisplaySettings {} }
    Component { id: themePage; Panels.AppearanceEditor {} }
    Component { id: settingsStyle; Panels.AppearanceEditor { target: "settings" } }
    Component { id: trayStyle; Panels.AppearanceEditor { target: "trayMenu" } }
    Component { id: barStyle; Panels.AppearanceEditor { target: "bar" } }
    Component { id: dashboardStyle; Panels.AppearanceEditor { target: "dashboard" } }
    Component { id: launcherStyle; Panels.AppearanceEditor { target: "launcher" } }
    Component { id: controlsStyle; Panels.AppearanceEditor { target: "controlCenter" } }
    Component { id: toastStyle; Panels.AppearanceEditor { target: "notifications" } }
    Component { id: flyoutStyle; Panels.AppearanceEditor { target: "flyout" } }
    Component { id: lockStyle; Panels.AppearanceEditor { target: "lockScreen" } }
    Component { id: powerStyle; Panels.AppearanceEditor { target: "powerMenu" } }
    Component { id: recorderKeys; Panels.KeybindingsSettings { desktop:true; recorder:true } }
    Component { id: desktopKeys; Panels.KeybindingsSettings { desktop: true } }
    Component { id: panelKeys; Panels.KeybindingsSettings { desktop: false } }
    Component { id: windowsPage; Panels.MangoSettings { mangoPage: "windows" } }
    Component { id: effectsPage; Panels.MangoSettings { mangoPage: "effects" } }
    Component { id: rulesPage; Panels.MangoSettings { mangoPage: "rules" } }
    Component { id: launcherPage; Panels.LauncherSizing { results: false } }
    Component { id: resultsPage; Panels.LauncherSizing { results: true } }
    Component { id: controlPage; Panels.ControlSettings {} }
    Component { id: powerPage; Panels.PowerSettings {} }

    Component {
        id: interfacePage
        ColumnLayout {
            spacing: 12
            Panels.SettingsSection { title: "All panels" }
            RowLayout {
                Layout.fillWidth: true
                DashMono { section: "settings"; text: "Close button"; Layout.preferredWidth: 170 }
                ChoiceStrip {
                    Layout.fillWidth: true
                    choices: ["text", "icon"]
                    selected: Theme.closeIcon ? 1 : 0
                    onPicked: index => {
                        Theme.closeIcon = index === 1;
                        Theme.saveAppearance();
                    }
                }
            }
            Panels.SettingsSection { title: "Settings window" }
            Panels.SettingsOptions { keys: ["settingsX"] }
            Panels.SettingsToggles { entries: [["settings","Page title and close button"]] }
            Panels.SettingsSection { title: "Other headers" }
            Panels.SettingsToggles { entries: [["trayMenu","Tray menu"],["polkit","Polkit authentication"]] }
            Panels.SettingsSection { title: "Restore defaults" }
            Repeater {
                model: ["Reset all panel positions and layouts", "Clear all custom styles and widget preferences"]
                delegate: DashCommand {
                    required property int index
                    required property string modelData
                    section: "settings"
                    text: confirm.running ? "Click again to confirm" : modelData
                    color: confirm.running ? Theme.error : Theme.primary
                    Timer { id: confirm; interval: 3000 }
                    onTriggered: {
                        if (!confirm.running) { confirm.start(); return; }
                        confirm.stop();
                        if (index === 1) Theme.clearAllOverrides();
                        else browser.resetOptions(Theme.layoutOptions);
                    }
                }
            }
        }
    }
    function resetOptions(options) {
        const next = Object.assign({}, Theme.layout);
        for (const option of options) delete next[option.key];
        Theme.layout = next;
        Theme.saveAppearance();
    }

    Component {
        id: barPage
        ColumnLayout {
            spacing: 12
            Panels.SettingsSection { title: "Position and size" }
            Panels.SettingsOptions { keys: ["barEdge","barStyle"] }
            RowLayout {
                Layout.fillWidth: true
                DashMono { section:"settings"; text:"Height"; Layout.preferredWidth: 150 }
                SettingSlider {
                    Layout.fillWidth: true
                    from: 24; to: 56
                    value: Theme.globalBarHeight
                    onEdited: v => Theme.setGlobalBarHeight(v)
                }
                DashMono { section:"settings"; text: Theme.globalBarHeight + " px" }
            }
            Panels.SettingsSection { title: "Module placement" }
            Repeater {
                model: ["left","center","right"]
                delegate: RowLayout {
                    required property string modelData
                    Layout.fillWidth: true
                    DashMono { section:"settings"; text:modelData; color:Theme.primary; Layout.preferredWidth: 88 }
                    DashMono {
                        section:"settings"
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        maximumLineCount: 6
                        text: Theme.barModulesForZone(modelData).map(id => Theme.barModuleLabel(id)).join("  ·  ") || "Empty"
                    }
                }
            }
            DashCommand {section:"settings"; text:"Arrange bar modules  →"; onTriggered:browser.navigate("bar")}
        }
    }
    Component {
        id: behaviorPage
        ColumnLayout {
            spacing: 12
            Panels.SettingsSection { title: "Panel animation" }
            Panels.SettingsOptions { keys:["dynamicIsland"] }
            Panels.SettingsOptions { visible: Theme.dynamicIsland; keys:["islandPlacement","keepBarOnHover"] }
            Panels.SettingsSection {
                title: "Use Dynamic Island for"
                subtitle: "Turn a panel off to use its regular position and animation."
            }
            GridLayout {
                Layout.fillWidth: true
                columns: width < 510 ? 1 : 2
                columnSpacing: 28
                rowSpacing: 7
                Repeater {
                    model: [
                        ["dashboard","Dashboard"], ["controlCenter","Control center"],
                        ["notifications","Notification pop-ups"], ["notificationCenter","Notification center"],
                        ["launcher","App launcher"], ["clipboard","Clipboard"],
                        ["powerMenu","Power menu"], ["recorder","Recorder menu"],
                        ["wallpaper","Wallpaper picker"], ["flyout","Status flyouts"],
                        ["settings","Settings"], ["trayMenu","Tray menus"],
                        ["polkit","Polkit authentication"]
                    ]
                    delegate: RowLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.minimumHeight: 30
                        DashMono {
                            section: "settings"
                            text: modelData[1]
                            Layout.fillWidth: true
                            fontSizeMode: Text.HorizontalFit
                            minimumPixelSize: 10
                        }
                        PanelSwitch {
                            checked: Theme.islandEnabled(modelData[0])
                            onToggled: Theme.setOverride(modelData[0], "useIsland", !checked)
                        }
                    }
                }
            }
            Panels.SettingsSection { title: "Open on hover" }
            Panels.SettingsOptions { keys:["hoverDashboard","hoverControl","hoverNotifications"] }
        }
    }
    property string moduleId: "clock"
    Component { id: modulesPage; Panels.ModuleSettings { selectedModule: browser.moduleId; onSelected: key => browser.moduleId = key } }
    Component {
        id: clipboardPage
        ColumnLayout {
            spacing: 12
            Panels.SettingsSection { title:"Clipboard height" }
            ChoiceStrip {
                Layout.fillWidth:true
                choices:["expand for images","fixed","fit results"]
                selected:Theme.launcherOptions.clipboardSizing ?? 0
                onPicked:i => Theme.setOverride("launcher","clipboardSizing",i)
            }
            Panels.SettingsToggles { entries:[["clipboard","Clipboard header"]] }
            DashCommand {
                section: "settings"
                text: "Change shared window position  →"
                onTriggered: browser.choose(browser.pageIndex, 0)
            }
        }
    }
    Component { id: dashboardPage; Panels.DashboardSettings {} }
    Component {
        id: toastPage
        ColumnLayout {
            spacing: 12
            Panels.SettingsSection { title:"Notification position"; subtitle:Theme.islandFor("notifications") ? "With Dynamic Island on, pop-ups follow the bar when no panel is open." : "" }
            Panels.SettingsOptions { keys:["toastX","toastEdge"] }
            Panels.SettingsToggles { entries:[["notifications","App name and time"]] }
        }
    }
    Component {
        id: inboxPage
        ColumnLayout {
            spacing: 12
            Panels.SettingsToggles { entries:[["notificationCenter","Notification center header"]] }
            Panels.AppearanceEditor { target:"notificationCenter" }
        }
    }
    Component {
        id: flyoutPage
        ColumnLayout {
            spacing: 12
            Panels.SettingsSection { title:"Volume, brightness and keyboard indicators" }
            Panels.SettingsOptions { keys:["flyoutX","flyoutY","flyoutMotion"] }
        }
    }
    Component {
        id: powerMenuPage
        ColumnLayout {
            spacing: 12
            Panels.SettingsSection { title:"Placement" }
            Panels.SettingsOptions { keys:["powerX","powerEdge"] }
            Panels.SettingsSection { title:"Actions" }
            Panels.SettingsOptions { keys:["powerDirection","powerLabels"] }
            Panels.SettingsToggles { entries:[["powerMenu","Show header"]] }
        }
    }
    Component {
        id: lockPage
        ColumnLayout {
            spacing: 12
            Panels.SettingsSection { title:"Unlock prompt" }
            Panels.SettingsOptions { keys:["lockAlign","lockScale","lockBox"] }
            Panels.SettingsOptions { visible: Theme.layout.lockBox !== 1; keys:["lockOutline"] }
            Panels.SettingsOptions { keys:["lockField"] }
            Panels.SettingsSection { title:"Visible while locked" }
            Panels.SettingsToggles { entries:[["lockScreen","Username"]] }
            Panels.SettingsOptions { keys:["lockTime"] }
            Panels.SettingsOptions { visible: Theme.layout.lockTime !== 1; keys:["lockClock"] }
            Panels.SettingsOptions { keys:["lockDate","lockLayout","lockCaps","lockBattery","lockStats","lockMedia"] }
            Panels.SettingsSection { title:"Motion" }
            Panels.SettingsOptions { keys:["lockMotion"] }
            Panels.SettingsOptions { visible: Theme.layout.lockMotion !== 1; keys:["lockTyping","lockZoom"] }
            DashCommand { section:"settings"; text:"Reset lock screen layout"; onTriggered:browser.resetOptions(Theme.lockOptions) }
        }
    }
    Component { id: workspacesPage; Panels.WorkspaceSettings {} }
    Component {
        id: barModulesPage
        ColumnLayout {
            spacing:12
            Panels.SettingsSection { title:"Modules" }
            Panels.ModuleOrder { viewport:flick; onCustomize:id=>{browser.moduleId=id;browser.choose(browser.pageIndex,3)} }
            Panels.SettingsSection { title:"Customize module" }
            Panels.ModuleSettings { selectedModule:browser.moduleId; onSelected:key=>browser.moduleId=key }
        }
    }
    Component {
        id: orderPage
        ColumnLayout {
            spacing: 12
            Panels.SettingsSection { title: "Enabled modules"; subtitle: "Drag between zones to move a module." }

            Panels.ModuleOrder {
                viewport: flick
                onCustomize: id => { browser.moduleId = id; browser.choose(browser.pageIndex, 1); }
            }
            Panels.SettingsSection { visible: !!Theme.disabledBarModules().length; title: "Available modules" }
            Repeater {
                model: Theme.disabledBarModules()
                delegate: DashCommand {
                    required property string modelData
                    section: "settings"
                    text: "+ " + Theme.barModuleLabel(modelData).toLowerCase()
                    onTriggered: Theme.setBarModuleEnabled(modelData, true)
                }
            }
            DashRule {}
            DashCommand { section: "settings"; text: "Reset module order and visibility"; onTriggered: Theme.resetBarModules() }
        }
    }
    Component { id: screenshotsPage; Panels.CaptureSettings {} }
    Component { id: filesPage; Panels.ScreenshotFiles {} }
    Component { id: wallpaperPage; Panels.WallpaperSettings {} }
    Component { id: backdropPage; Panels.LockBackdropSettings {} }
}
