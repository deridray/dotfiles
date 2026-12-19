pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

Singleton {
    id: root

    // Typography & layout tokens
    readonly property string fontFamily: "Google Sans"
    readonly property string barIconFamily: "Font Awesome 7 Free Solid"
    readonly property string monoFamily: "JetBrainsMono Nerd Font"
    readonly property int barHeight: Math.max(24, Math.round(root.globalBarHeight))
    readonly property int padS: 12
    readonly property int fontSize: 13
    readonly property int iconSize: 14

    // Global appearance (persisted to appearance.json)
    property real globalRadius: 16
    property real globalOpacity: 1.0
    property bool closeIcon: false
    property real globalAnimationSpeed: 1.0
    readonly property real mediaScrollSpeed: Number(overrideFor("media").scrollSpeed ?? 4)
    property bool animationsEnabled: true
    property bool animationsFollowMango: false
    property string globalFont: "Google Sans"
    property real globalFontSize: 13
    property int globalFontWeight: 400
    property real globalBarHeight: 34
    property real globalSpacing: 6
    property real globalMargin: 6
    property real globalPadding: 8
    // Gamma controls are applied through Gammastep by GammaService.
    property bool gammaEnabled: false
    property real gammaMaster: 1.0
    property real gammaRed: 1.0
    property real gammaGreen: 1.0
    property real gammaBlue: 1.0
    property real gammaBrightness: 1.0
    property var overrides: ({})

    property var pinnedApps: []
    property var pinnedEmojis: []
    property string wallpaperDirectory: "~/wallpapers"
    readonly property var screenshotActions: ["copy + save", "save only", "copy only"]
    property bool screenshotFreeze: false
    property int screenshotAction: 0
    property int fullscreenAction: 2
    property string screenshotDirectory: "~/pictures/screenshots"
    property string screenshotFormat: "%Y-%m-%d_%H-%M-%S-%L"

    function screenshotName(pattern: string, mode: string): string {
        const now = new Date();
        const formats = { Y: "yyyy", m: "MM", d: "dd", H: "HH", M: "mm", S: "ss", L: "zzz" };
        const name = pattern.trim().replace(/\.png$/i, "")
            .replace(/\{mode\}/g, mode)
            .replace(/%([YmdHMSL%])/g, (_, key) => key === "%" ? "%" : Qt.formatDateTime(now, formats[key]))
            .replace(/[\/\x00-\x1f]/g, "-");
        return (name || "screenshot") + ".png";
    }
    property string currentWallpaper: ""
    property string wallpaperLayout: "grid"
    property int wallpaperColumns: 4
    property int wallpaperPreviewSize: 150
    property bool mangoRadiusSync: false
    readonly property real syncedRadius: mangoRadiusSync ? (MangoConfig.values.border_radius ?? -1) : -1
    onSyncedRadiusChanged: {
        if (syncedRadius >= 0 && globalRadius !== syncedRadius) {
            globalRadius = syncedRadius;
            saveAppearance();
        }
    }
    property var shortcuts: ({})
    readonly property int launcherPreset: layout.launcherSize || 0
    readonly property var launcherWidths: [620, 400, 760]
    readonly property var launcherRows: [9, 5, 10]
    readonly property var launcherOptions: overrideFor("launcher")
    readonly property int launcherWidth: launcherOptions["width" + launcherPreset] ?? launcherWidths[launcherPreset]
    readonly property int launcherRowCount: launcherOptions["rows" + launcherPreset] ?? launcherRows[launcherPreset]
    readonly property int launcherIconSize: launcherOptions.iconSize ?? 22
    readonly property int launcherRowHeight: Math.max(launcherOptions.rowHeight ?? 42,
        launcherIconSize + 6, fontSizeFor("launcher") + 10)
    readonly property int launcherRowGap: launcherOptions.rowGap ?? 4
    readonly property int launcherIconGap: launcherOptions.iconGap ?? 12
    readonly property int launcherRowPadding: launcherOptions.rowPadding ?? 10

    function togglePin(id: string, emoji: bool): void {
        if (!id) return;
        const pins = emoji ? pinnedEmojis : pinnedApps;
        const next = pins.includes(id) ? pins.filter(key => key !== id) : pins.concat([id]);
        if (emoji) pinnedEmojis = next;
        else pinnedApps = next;
        saveAppearance();
    }

    // Values are option indices. Missing settings use the first choice.
    readonly property var layoutOptions: [
        { key: "barStyle", label: "Bar style", choices: ["Islands", "Single line", "Center only"] },
        { key: "dynamicIsland", label: "Dynamic island", choices: ["Off", "On"] },
        { key: "islandPlacement", label: "Panel origin", choices: ["Module", "Center"] },
        { key: "barEdge", label: "Bar position", choices: ["Top", "Bottom"] },
        { key: "launcherX", label: "Launcher alignment", choices: ["Center", "Left", "Right"] },
        { key: "launcherY", label: "Launcher position", choices: ["Middle", "Top", "Bottom"] },
        { key: "launcherSize", label: "Launcher layout", choices: ["Standard", "Compact", "Wide"] },
        { key: "dashboardX", label: "Dashboard", choices: ["Center", "Left", "Right"] },
        { key: "powerX", label: "Power alignment", choices: ["Center", "Left", "Right"] },
        { key: "powerEdge", label: "Power position", choices: ["Top", "Middle", "Bottom"] },
        { key: "powerDirection", label: "Power layout", choices: ["Row", "Column"] },
        { key: "powerLabels", label: "Power buttons", choices: ["Both", "Icons", "Text"] },
        { key: "settingsX", label: "Settings", choices: ["Center", "Left", "Right"] },
        { key: "flyoutX", label: "Flyout alignment", choices: ["Center", "Left", "Right"] },
        { key: "flyoutY", label: "Flyout position", choices: ["Bottom", "Middle", "Top"] },
        { key: "flyoutMotion", label: "Flyout transition", choices: ["Slide", "Fade", "Off"] },
        { key: "toastX", label: "Notifications", choices: ["Right", "Left", "Center"] },
        { key: "toastEdge", label: "Notification position", choices: ["Top", "Bottom"] }
    ]
    readonly property var hoverOptions: [
        { key: "hoverDashboard", label: "Dashboard", choices: ["Off", "On"] },
        { key: "hoverControl", label: "Control center", choices: ["Off", "On"] },
        { key: "hoverNotifications", label: "Notifications", choices: ["Off", "On"] },
        { key: "keepBarOnHover", label: "Keep bar visible", choices: ["Off", "On"] },

    ]
    readonly property var lockOptions: [
        { key: "lockAlign", label: "position", choices: ["Center", "Left", "Right"] },
        { key: "lockBackdrop", label: "background", choices: ["Blur", "Wallpaper", "Solid"] },
        { key: "lockBox", label: "Show box", choices: ["On", "Off"] },
        { key: "lockOutline", label: "Box outline", choices: ["On", "Off"] },
        { key: "lockField", label: "Password background", choices: ["On", "Off"] },
        { key: "lockTime", label: "Show clock", choices: ["On", "Off"] },
        { key: "lockDate", label: "Show date", choices: ["On", "Off"] },
        { key: "lockLayout", label: "Keyboard layout", choices: ["On", "Off"] },
        { key: "lockCaps", label: "Caps Lock indicator", choices: ["On", "Off"] },
        { key: "lockTyping", label: "Typing feedback", choices: ["On", "Off"] },
        { key: "lockZoom", label: "Wallpaper zoom", choices: ["On", "Off"] },
        { key: "lockClock", label: "Clock format", choices: ["24h", "Seconds", "12h"] },
        { key: "lockScale", label: "size", choices: ["Normal", "Small", "Large"] },
        { key: "lockMotion", label: "animations", choices: ["On", "Off"] },
        { key: "lockStats", label: "CPU / RAM", choices: ["On", "Off"] },
        { key: "lockBattery", label: "battery", choices: ["On", "Off"] },
        { key: "lockMedia", label: "track title", choices: ["Off", "On"] }
    ]
    property var layout: ({})
    // Panel identity is independent of shared styling and shared windows.
    function islandEnabled(id: string): bool {
        return overrideFor(id).useIsland ?? (id !== "trayMenu");
    }
    function islandFor(id: string): bool {
        return dynamicIsland && islandEnabled(id);
    }
    function keepBarFor(id: string): bool {
        return islandFor(id) && layout.keepBarOnHover === 1;
    }
    readonly property bool bottomBar: layout.barEdge === 1
    readonly property bool centerOnly: layout.barStyle === 2
    readonly property bool dynamicIsland: layout.dynamicIsland === 1
    readonly property bool singleBar: layout.barStyle === 1

    function setLayout(key: string, index: int): void {
        const next = Object.assign({}, layout);
        next[key] = index;
        layout = next;
        saveAppearance();
    }

    function animationMs(base: real, section: string): int {
        if (!animationsEnabled || (animationsFollowMango && Number(MangoConfig.values.animations ?? 1) === 0)) return 0;
        const local = Number(overrideFor(section).animationSpeed ?? 1.0);
        return Math.max(0, Math.round(base * globalAnimationSpeed * local));
    }

    function setAnimationSpeed(section: string, speed: real): void {
        const value = Math.max(0.25, Math.min(2.5, speed));
        if (section === "global") {
            globalAnimationSpeed = value;
            saveAppearance();
        } else setOverride(section, "animationSpeed", value);
    }

    function panelOffset(space: real, position: int, inset: real): real {
        const margin = Math.min(space / 2, inset);
        return Math.round(position === 1 ? margin : position === 2 ? space - margin : space / 2);
    }

    function backgroundFor(id: string, base: color): color {
        return withAlpha(base, surfaceOpacityFor(id));
    }

    function launcherX(space: real): real {
        return panelOffset(space, layout.launcherX || 0, marginFor("launcher"));
    }

    function launcherInset(bottom: bool): int {
        return Math.round(marginFor("launcher") + (bottom === bottomBar ? barHeight : 0));
    }

    function launcherY(space: real): real {
        const edge = layout.launcherY || 0;
        return panelOffset(space, edge, launcherInset(edge === 2));
    }

    // Bar module catalog and layout (persisted to appearance.json)
    readonly property var barModuleCatalog: [
        { id: "workspaces", label: "Workspaces" },
        { id: "media", label: "Media Player" },
        { id: "visualizer", label: "Audio Visualizer" },
        { id: "clock", label: "Clock" },
        { id: "tray", label: "Tray" },
        { id: "language", label: "Language" },
        { id: "network", label: "Network" },
        { id: "bluetooth", label: "Bluetooth" },
        { id: "volume", label: "Volume" },
        { id: "battery", label: "Battery" },
        { id: "notifications", label: "Notifications" },
        { id: "cpu", label: "CPU Usage" },
        { id: "ram", label: "RAM Usage" },
        { id: "recorder", label: "Recorder" },
        { id: "gpu", label: "GPU Usage" }
    ]

    function defaultBarModules(): var {
        return [
            { id: "workspaces", zone: "left", enabled: true },
            { id: "media", zone: "left", enabled: true },
            { id: "visualizer", zone: "left", enabled: true },
            { id: "clock", zone: "center", enabled: true },
            { id: "tray", zone: "right", enabled: true },
            { id: "language", zone: "right", enabled: true },
            { id: "network", zone: "right", enabled: true },
            { id: "bluetooth", zone: "right", enabled: true },
            { id: "volume", zone: "right", enabled: true },
            { id: "battery", zone: "right", enabled: true },
            { id: "notifications", zone: "right", enabled: true },
            { id: "recorder", zone: "right", enabled: true },
            { id: "cpu", zone: "right", enabled: false },
            { id: "ram", zone: "right", enabled: false },
            { id: "gpu", zone: "right", enabled: false }
        ];
    }

    property var barModules: defaultBarModules()

    readonly property var nestedElementIds: ["recorder", "workspaces", "media", "clock", "tray", "language", "network", "bluetooth", "volume", "battery", "notifications", "cpu", "ram", "gpu"]

    readonly property var elements: [
        { id: "bar", label: "Bar" },
        { id: "workspaces", label: "Workspaces" },
        { id: "media", label: "Media Player" },
        { id: "clock", label: "Clock" },
        { id: "tray", label: "Tray" },
        { id: "trayMenu", label: "Tray Menu" },
        { id: "language", label: "Language" },
        { id: "network", label: "Network" },
        { id: "bluetooth", label: "Bluetooth" },
        { id: "volume", label: "Volume" },
        { id: "battery", label: "Battery" },
        { id: "notifications", label: "Notifications" },
        { id: "notificationCenter", label: "Notification Center" },
        { id: "flyout", label: "Status Flyout" },
        { id: "dashboard", label: "Dashboard" },
        { id: "controlCenter", label: "Control Center" },
        { id: "launcher", label: "App Launcher" },
        { id: "lockScreen", label: "Lock Screen" },
        { id: "powerMenu", label: "Power Menu" },
        { id: "settings", label: "Settings Panel" }
    ]

    function headerVisible(id: string): bool {
        return overrideFor(id).showHeader !== false;
    }

    function overrideFor(id: string): var {
        return (overrides && overrides[id]) ? overrides[id] : ({});
    }

    function radiusFor(id: string): real {
        const o = overrideFor(id);
        if (o.radius === undefined || o.radius === null || o.radius === "") return globalRadius;
        return Number(o.radius);
    }

    // Opacity for top-level surfaces (bar, popups, panels)
    function surfaceOpacityFor(id: string): real {
        const o = overrideFor(id);
        if (o.opacity === undefined || o.opacity === null || o.opacity === "") return globalOpacity;
        return Number(o.opacity);
    }


    function isNestedElement(id: string): bool {
        return nestedElementIds.indexOf(id) !== -1;
    }

    // Effective opacity shown in the settings panel for an element
    function opacityForSetting(id: string): real {
        const o = overrideFor(id);
        if (o.opacity === undefined || o.opacity === null || o.opacity === "") {
            return isNestedElement(id) ? surfaceOpacityFor("bar") : globalOpacity;
        }
        return Number(o.opacity);
    }

    function fontFor(id: string): string {
        const o = overrideFor(id);
        if (o.font === undefined || o.font === null || o.font === "") return globalFont;
        return String(o.font);
    }

    function fontSizeFor(id: string): real {
        const o = overrideFor(id);
        if (o.fontSize === undefined || o.fontSize === null || o.fontSize === "") return globalFontSize;
        return Number(o.fontSize);
    }

    function fontWeightFor(id: string): int {
        const weight = Number(overrideFor(id).fontWeight ?? globalFontWeight);
        return Number.isFinite(weight) ? Math.max(100, Math.min(900, Math.round(weight / 100) * 100)) : 400;
    }

    function batteryGlyph(percent: int, state): string {
        if (state === UPowerDeviceState.Charging || state === UPowerDeviceState.PendingCharge) return "";
        if (state === UPowerDeviceState.FullyCharged || percent >= 95) return "";
        if (percent >= 65) return "";
        if (percent >= 40) return "";
        return percent > 15 ? "" : "";
    }

    function iconSizeFor(id: string): real {
        const size = Number(overrideFor(id).iconSize ?? iconSize);
        return Number.isFinite(size) ? Math.max(10, Math.min(48, size)) : iconSize;
    }

    function accentFor(id: string): color {
        const value = overrideFor(id).accentColor;
        return typeof value === "string" && /^#[0-9a-fA-F]{6}$/.test(value) ? value : primary;
    }

    function maxWidthFor(id: string, fallback: real): real {
        const width = Number(overrideFor(id).maxWidth ?? fallback);
        return Number.isFinite(width) ? Math.max(40, Math.min(600, width)) : fallback;
    }

    function hasFormat(id: string): bool {
        return typeof overrideFor(id).format === "string" && overrideFor(id).format.length > 0;
    }

    function formatHasIcon(id: string): bool {
        return hasFormat(id) && overrideFor(id).format.includes("{icon}");
    }

    // A small token formatter, deliberately limited to known values supplied by each module.
    function formatText(id: string, values: var, fallback: string): string {
        if (!hasFormat(id)) return fallback;
        return overrideFor(id).format.replace(/\{([a-zA-Z][a-zA-Z0-9]*)\}/g,
            (token, key) => Object.prototype.hasOwnProperty.call(values, key) ? String(values[key]) : token);
    }

    function spacingFor(id: string): real {
        const o = overrideFor(id);
        if (o.spacing === undefined || o.spacing === null || o.spacing === "") return globalSpacing;
        return Number(o.spacing);
    }

    function marginFor(id: string): real {
        const o = overrideFor(id);
        if (o.margin === undefined || o.margin === null || o.margin === "") return globalMargin;
        return Number(o.margin);
    }

    function paddingFor(id: string): real {
        const o = overrideFor(id);
        if (o.padding === undefined || o.padding === null || o.padding === "") return globalPadding;
        return Number(o.padding);
    }

    // Scales a base design pixel size (designed around 13px) to the effective font size
    function px(id: string, base: real): real {
        const scale = fontSizeFor(id) / 13.0;
        return Math.max(1, Math.round(Number(base) * scale * 10) / 10);
    }

    function hasOverride(id: string): bool {
        return Object.keys(overrideFor(id)).length > 0;
    }

    function withAlpha(c: color, factor: real): color {
        const base = (c && c.a !== undefined) ? c.a : 1.0;
        return Qt.rgba(c.r, c.g, c.b, Math.max(0, Math.min(1, base * factor)));
    }

    function setGlobalRadius(value: real): void {
        globalRadius = Math.max(0, Math.min(32, Math.round(value)));
        if (mangoRadiusSync) MangoConfig.setValue("border_radius", globalRadius);
        saveAppearance();
    }

    function setGlobalOpacity(value: real): void {
        globalOpacity = value;
        saveAppearance();
    }

    function setGlobalFont(value: string): void {
        globalFont = value;
        saveAppearance();
    }

    function setGlobalFontSize(value: real): void {
        globalFontSize = value;
        saveAppearance();
    }

    function setGlobalFontWeight(value: int): void {
        globalFontWeight = Math.max(100, Math.min(900, value));
        saveAppearance();
    }

    function setGlobalBarHeight(value: real): void {
        globalBarHeight = value;
        saveAppearance();
    }

    function setGlobalSpacing(value: real): void {
        globalSpacing = value;
        saveAppearance();
    }

    function setGlobalMargin(value: real): void {
        globalMargin = value;
        saveAppearance();
    }

    function setGlobalPadding(value: real): void {
        globalPadding = value;
        saveAppearance();
    }

    // ---- Bar module layout ----
    function barModuleLabel(id: string): string {
        const cat = barModuleCatalog;
        for (let i = 0; i < cat.length; i++) {
            if (cat[i].id === id) return cat[i].label;
        }
        return id;
    }

    function barModulesForZone(zone: string): var {
        const out = [];
        const mods = barModules || [];
        for (let i = 0; i < mods.length; i++) {
            const m = mods[i];
            if (m && m.enabled && m.zone === zone) out.push(m.id);
        }
        return out;
    }

    function disabledBarModules(): var {
        const out = [];
        const mods = barModules || [];
        for (let i = 0; i < mods.length; i++) {
            if (mods[i] && !mods[i].enabled) out.push(mods[i].id);
        }
        return out;
    }

    function normalizeBarModules(list): var {
        const zones = ["left", "center", "right"];
        const valid = {};
        const cat = barModuleCatalog;
        for (let i = 0; i < cat.length; i++) valid[cat[i].id] = true;
        const seen = {};
        const out = [];
        if (Array.isArray(list)) {
            for (let i = 0; i < list.length; i++) {
                const m = list[i];
                if (!m || typeof m.id !== "string" || !valid[m.id] || seen[m.id]) continue;
                seen[m.id] = true;
                out.push({
                    id: m.id,
                    zone: zones.indexOf(m.zone) !== -1 ? m.zone : "right",
                    enabled: m.enabled !== false
                });
            }
        }
        for (const module of defaultBarModules()) {
            if (seen[module.id]) continue;
            if (["language", "bluetooth", "visualizer"].includes(module.id)) {
                const neighbor = module.id === "visualizer" ? "media" : "network";
                const index = out.findIndex(item => item.id === neighbor);
                if (index < 0) out.push(module);
                else out.splice(index + (module.id === "language" ? 0 : 1), 0,
                    { id: module.id, zone: out[index].zone, enabled: true });
            } else out.push(["media", "recorder"].includes(module.id) ? module : { id: module.id, zone: "right", enabled: false });
        }
        return out;
    }

    function setBarModuleEnabled(id: string, enabled: bool): void {
        const list = [];
        const mods = barModules || [];
        for (let i = 0; i < mods.length; i++) {
            const m = mods[i];
            if (!m) continue;
            list.push({ id: m.id, zone: m.zone, enabled: m.id === id ? enabled : m.enabled });
        }
        barModules = list;
        saveAppearance();
    }

    // The insertion index is measured before removing the dragged row.
    function placeBarModule(id: string, zone: string, slot: int): void {
        if (!["left", "center", "right"].includes(zone)) return;
        const source = barModules.find(m => m.id === id && m.enabled);
        if (!source) return;
        const order = barModulesForZone(zone);
        const old = order.indexOf(id);
        if (old >= 0 && (slot === old || slot === old + 1)) return;
        const list = barModules.filter(m => m.id !== id);
        const before = order[slot];
        const index = before ? list.findIndex(m => m.id === before) : list.length;
        list.splice(index, 0, { id: id, zone: zone, enabled: true });
        barModules = list;
        saveAppearance();
    }

    function iconsFor(id: string): bool {
        return overrideFor(id).icons !== false;
    }

    function resetBarModules(): void {
        barModules = defaultBarModules();
        saveAppearance();
    }

    readonly property int workspaceMarker: {
        const marker = overrideFor("workspaces").marker ?? 0;
        return marker === 1 && !iconsFor("workspaces") ? 0 : marker;
    }

    function setWorkspaceMarker(index: int): void {
        updateOverrides("workspaces", index === 1 ? {marker: index, icons: true} : {marker: index});
    }

    function setModuleDisplay(id: string, mode: int): void {
        updateOverrides(id, {icons: true, displayMode: mode});
    }

    function setOverride(id: string, key: string, value): void {
        const changes = {};
        changes[key] = value;
        updateOverrides(id, changes);
    }

    function updateOverrides(id: string, changes: var): void {
        const next = Object.assign({}, overrides);
        next[id] = Object.assign({}, overrideFor(id), changes);
        overrides = next;
        saveAppearance();
    }

    function clearOverride(id: string): void {
        const next = {};
        for (const k in overrides) {
            if (k !== id) next[k] = Object.assign({}, overrides[k]);
        }
        overrides = next;
        saveAppearance();
    }

    function clearOverrideKey(id: string, key: string): void {
        if (!overrides[id]) return;
        const next = {};
        for (const k in overrides) next[k] = Object.assign({}, overrides[k]);
        if (next[id]) {
            delete next[id][key];
            if (Object.keys(next[id]).length === 0) delete next[id];
        }
        overrides = next;
        saveAppearance();
    }

    function clearAllOverrides(): void {
        overrides = ({});
        saveAppearance();
    }

    function loadAppearance(textData: string): void {
        try {
            const data = JSON.parse(textData);
            if (!data || typeof data !== "object") return;
            if (typeof data.wallpaperDirectory === "string") wallpaperDirectory = data.wallpaperDirectory;
            if (typeof data.screenshotFreeze === "boolean") screenshotFreeze = data.screenshotFreeze;
            for (const key of ["screenshotAction", "fullscreenAction"]) {
                if ([0, 1, 2].includes(data[key])) root[key] = data[key];
            }
            for (const key of ["screenshotDirectory", "screenshotFormat"]) {
                if (typeof data[key] === "string" && data[key].trim()) root[key] = data[key].trim();
            }
            if (typeof data.currentWallpaper === "string") currentWallpaper = data.currentWallpaper;
            if (["grid", "row"].includes(data.wallpaperLayout)) wallpaperLayout = data.wallpaperLayout;
            if (Number.isInteger(data.wallpaperColumns)) wallpaperColumns = Math.max(2, Math.min(6, data.wallpaperColumns));
            if (Number.isInteger(data.wallpaperPreviewSize)) wallpaperPreviewSize = Math.max(100, Math.min(240, data.wallpaperPreviewSize));
            shortcuts = data.shortcuts ?? {};
            if (typeof data.globalRadius === "number") globalRadius = Math.max(0, data.globalRadius);
            if (typeof data.mangoRadiusSync === "boolean") mangoRadiusSync = data.mangoRadiusSync;
            if (typeof data.closeIcon === "boolean") closeIcon = data.closeIcon;
            if (typeof data.animationsEnabled === "boolean") animationsEnabled = data.animationsEnabled;
            if (typeof data.animationsFollowMango === "boolean") animationsFollowMango = data.animationsFollowMango;
            if (typeof data.globalAnimationSpeed === "number") globalAnimationSpeed = Math.max(0.25, Math.min(2.5, data.globalAnimationSpeed));
            if (typeof data.globalOpacity === "number") globalOpacity = Math.max(0, Math.min(1, data.globalOpacity));
            if (typeof data.globalFont === "string" && data.globalFont.length > 0) globalFont = data.globalFont;
            if (typeof data.globalFontSize === "number" && data.globalFontSize > 0) globalFontSize = data.globalFontSize;
            if (typeof data.globalFontWeight === "number") globalFontWeight = Math.max(100, Math.min(900, data.globalFontWeight));
            if (typeof data.globalBarHeight === "number") globalBarHeight = Math.max(24, Math.min(64, data.globalBarHeight));
            if (typeof data.globalSpacing === "number") globalSpacing = Math.max(0, Math.min(30, data.globalSpacing));
            if (typeof data.globalMargin === "number") globalMargin = Math.max(0, Math.min(40, data.globalMargin));
            if (typeof data.globalPadding === "number") globalPadding = Math.max(0, Math.min(30, data.globalPadding));
            if (typeof data.gammaEnabled === "boolean") gammaEnabled = data.gammaEnabled;
            if (Number.isFinite(data.gammaMaster)) gammaMaster = Math.max(0.5, Math.min(2.5, data.gammaMaster));
            if (Number.isFinite(data.gammaRed)) gammaRed = Math.max(0.5, Math.min(1.5, data.gammaRed));
            if (Number.isFinite(data.gammaGreen)) gammaGreen = Math.max(0.5, Math.min(1.5, data.gammaGreen));
            if (Number.isFinite(data.gammaBlue)) gammaBlue = Math.max(0.5, Math.min(1.5, data.gammaBlue));
            if (Number.isFinite(data.gammaBrightness)) gammaBrightness = Math.max(0.5, Math.min(1.0, data.gammaBrightness));
            const saved = {};
            for (const option of layoutOptions.concat(lockOptions, hoverOptions)) {
                const index = data.layout?.[option.key];
                if (Number.isInteger(index) && index >= 0 && index < option.choices.length)
                    saved[option.key] = index;
            }
            layout = saved;
            for (const key of ["pinnedApps", "pinnedEmojis"]) {
                root[key] = Array.isArray(data[key])
                    ? data[key].filter((id, i, all) => typeof id === "string" && !!id && all.indexOf(id) === i) : [];
            }
            if (data.overrides && typeof data.overrides === "object") overrides = data.overrides;
            if (Array.isArray(data.barModules)) barModules = normalizeBarModules(data.barModules);
        } catch (e) {
            // ignore malformed settings file
        }
    }

    function saveAppearance(): void { saveDelay.restart() }

    Timer {
        id: saveDelay
        interval: 80
        onTriggered: root.writeAppearance()
    }

    function writeAppearance(): void {
        if (!appearanceFile) return;
        appearanceFile.setText(JSON.stringify({
            wallpaperDirectory: wallpaperDirectory,
            screenshotFreeze: screenshotFreeze,
            screenshotAction: screenshotAction,
            fullscreenAction: fullscreenAction,
            screenshotDirectory: screenshotDirectory,
            screenshotFormat: screenshotFormat,
            currentWallpaper: currentWallpaper,
            wallpaperLayout: wallpaperLayout,
            wallpaperColumns: wallpaperColumns,
            wallpaperPreviewSize: wallpaperPreviewSize,
            shortcuts: shortcuts,
            globalRadius: globalRadius,
            mangoRadiusSync: mangoRadiusSync,
            globalOpacity: globalOpacity,
            closeIcon: closeIcon,
            animationsEnabled: animationsEnabled,
            animationsFollowMango: animationsFollowMango,
            globalAnimationSpeed: globalAnimationSpeed,
            globalFont: globalFont,
            globalFontSize: globalFontSize,
            globalFontWeight: globalFontWeight,
            globalBarHeight: globalBarHeight,
            globalSpacing: globalSpacing,
            globalMargin: globalMargin,
            globalPadding: globalPadding,
            gammaEnabled: gammaEnabled,
            gammaMaster: gammaMaster,
            gammaRed: gammaRed,
            gammaGreen: gammaGreen,
            gammaBlue: gammaBlue,
            gammaBrightness: gammaBrightness,
            pinnedApps: pinnedApps,
            pinnedEmojis: pinnedEmojis,
            layout: layout,
            barModules: barModules,
            overrides: overrides
        }, null, 2));
    }

    // Matugen palette (live-reloaded from colors.css)
    property color background: "#14140c"
    property color surface: "#14140c"
    property color surfaceLow: "#1c1c14"
    property color surfaceContainer: "#212018"
    property color surfaceContainerHigh: "#2b2a22"
    property color surfaceContainerHighest: "#36352c"
    property color surfaceBright: "#3b3930"
    property color textOnSurface: "#e6e2d5"
    property color textOnSurfaceVariant: "#cac7b6"
    property color primary: "#ceca75"
    property color textOnPrimary: "#333200"
    property color primaryContainer: "#4b4900"
    property color textOnPrimaryContainer: "#eae68e"
    property color secondary: "#cbc8a4"
    property color secondaryContainer: "#49482c"
    property color textOnSecondaryContainer: "#e8e4bf"
    property color tertiary: "#a5d0bb"
    property color tertiaryContainer: "#264e3f"
    property color error: "#ffb4ab"
    property color textOnError: "#690005"
    property color errorContainer: "#93000a"
    property color outline: "#939181"
    property color outlineVariant: "#48473a"

    function parseColors(cssText: string): void {
        if (!cssText) return;
        const map = {};
        const re = /@define-color\s+([a-zA-Z0-9_]+)\s+(#[0-9a-fA-F]{6,8})\s*;/g;
        let match;
        while ((match = re.exec(cssText)) !== null) {
            map[match[1]] = match[2];
        }

        if (map.background) background = map.background;
        if (map.surface) surface = map.surface;
        if (map.surface_container_low) surfaceLow = map.surface_container_low;
        if (map.surface_container) surfaceContainer = map.surface_container;
        if (map.surface_container_high) surfaceContainerHigh = map.surface_container_high;
        if (map.surface_container_highest) surfaceContainerHighest = map.surface_container_highest;
        if (map.surface_bright) surfaceBright = map.surface_bright;
        if (map.on_surface) textOnSurface = map.on_surface;
        if (map.on_surface_variant) textOnSurfaceVariant = map.on_surface_variant;
        if (map.primary) primary = map.primary;
        if (map.on_primary) textOnPrimary = map.on_primary;
        if (map.primary_container) primaryContainer = map.primary_container;
        if (map.on_primary_container) textOnPrimaryContainer = map.on_primary_container;
        if (map.secondary) secondary = map.secondary;
        if (map.secondary_container) secondaryContainer = map.secondary_container;
        if (map.on_secondary_container) textOnSecondaryContainer = map.on_secondary_container;
        if (map.tertiary) tertiary = map.tertiary;
        if (map.tertiary_container) tertiaryContainer = map.tertiary_container;
        if (map.error) error = map.error;
        if (map.on_error) textOnError = map.on_error;
        if (map.error_container) errorContainer = map.error_container;
        if (map.outline) outline = map.outline;
        if (map.outline_variant) outlineVariant = map.outline_variant;
    }

    FileView {
        id: colorsFile
        blockLoading: !!Quickshell.env("QS_LOCK_ACTION")
        path: Quickshell.shellPath("colors.css")
        watchChanges: true
        printErrors: false
        onLoaded: root.parseColors(text())
        onFileChanged: reload()
    }

    FileView {
        id: appearanceFile
        blockLoading: !!Quickshell.env("QS_LOCK_ACTION")
        path: Quickshell.shellPath("appearance.json")
        watchChanges: false
        printErrors: false
        onLoaded: root.loadAppearance(text())
    }
}
