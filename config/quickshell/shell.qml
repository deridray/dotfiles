//@ pragma UseQApplication

import Quickshell
import Quickshell.Io
import "components"
import "services"

ShellRoot {
    // Keep the gamma process alive when the dashboard is closed.
    property var gammaService: GammaService
    property var powerService: PowerService
    PolkitPrompt {}
    LazyLoader {
        id: screenshot
        ScreenshotTool {
            onDismissed: screenshot.active = false
        }
    }
    IpcHandler {
        target: "screenshot"
        function toggle(): void {
            screenshot.active = true;
            screenshot.item.toggle();
        }
        function shadowplay(): void { fullscreen(); }
        function fullscreen(): void {
            screenshot.active = true;
            screenshot.item.fullscreen();
        }
    }

    Variants {
        model: Quickshell.screens

        Bar {
            required property var modelData
            screen: modelData
        }
    }

    StatusFlyout {}
    RecorderOverlay { screen: Quickshell.screens[0] ?? null }

    NotificationToasts {
        screen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
    }

    AppLauncher {
        id: launcher
    }

    IpcHandler {
        target: "launcher"

        function toggle(): void { launcher.toggle() }
        function open(): void { launcher.openMenu() }
        function openMode(mode: string): void { launcher.openMode(mode) }
        function close(): void { if (!launcher.clipboardOpen) launcher.close() }
    }

    IpcHandler {
        target: "clipboard"
        function toggle(): void {
            if (launcher.clipboardOpen) launcher.close();
            else launcher.openClipboard();
        }
        function open(): void { launcher.openClipboard() }
        function close(): void { if (launcher.clipboardOpen) launcher.close() }
    }

    LazyLoader {
        id: wallpaper
        active: false
        WallpaperSwitcher {
            onDismissed: if (!open) wallpaper.active = false
        }
    }

    IpcHandler {
        target: "wallpaper"
        function toggle(): void {
            wallpaper.active = true;
            wallpaper.item.open = !wallpaper.item.open;
        }
        function open(): void {
            wallpaper.active = true;
            wallpaper.item.open = true;
        }
    }

}
