//@ pragma UseQApplication

import Quickshell
import Quickshell.Io
import "components"
import "components" as Panels

ShellRoot {
    Variants {
        model: Quickshell.screens

        Bar {
            required property var modelData
            screen: modelData
        }
    }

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
        function close(): void { launcher.close() }
    }

    LazyLoader {
        id: history
        active: false
        ClipboardPanel {
            onDismissed: history.active = false
        }
    }

    IpcHandler {
        target: "clipboard"
        function toggle(): void { history.active = !history.active }
        function open(): void { history.active = true }
        function close(): void { history.active = false }
    }

    LazyLoader {
        id: wallpaper
        active: false
        Panels.WallpaperSwitcher {
            onOpenChanged: if (!open) wallpaper.active = false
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
