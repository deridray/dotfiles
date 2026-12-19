import Quickshell
import "." as Panels

Panels.ActionMenu {
    headingText: "session"
    shortcutGroup: "Power"
    layerName: "quickshell-power"
    actions: [
        { key: "lock", label: "lock", icon: "󰌾" },
        { key: "suspend", label: "suspend", icon: "󰒲", confirm: true },
        { key: "logout", label: "log out", icon: "󰍃", confirm: true },
        { key: "reboot", label: "restart", icon: "󰜉", confirm: true },
        { key: "poweroff", label: "power off", icon: "󰐥", confirm: true }
    ]
    onActivated: key => Quickshell.execDetached(["bash", Quickshell.shellPath("session-action.sh"), key])
}
