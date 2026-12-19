import QtQuick
import QtQuick.Layouts
import "../services"
import "../components"

ColumnLayout {
    spacing: 12
    SettingsSection { title:"Background" }
    SettingsOptions { keys:["lockBackdrop"] }
    ColumnLayout {
        visible: Theme.layout.lockBackdrop !== 2
        Layout.fillWidth: true
        spacing: 8
        SettingsSection {
            title: "Wallpaper treatment"
            subtitle: "Tune the image behind the lock screen"
        }
        RowLayout {
            Layout.fillWidth: true
            DashMono { section: "settings"; text: "dark overlay"; Layout.preferredWidth: 160 }
            SettingSlider {
                Layout.fillWidth: true
                from: 0; to: 0.9; stepSize: 0.05
                value: Number(Theme.overrideFor("lockScreen").shade ?? 0.52)
                onEdited: value => Theme.setOverride("lockScreen", "shade", value)
            }
            DashMono { section: "settings"; text: Math.round(Number(Theme.overrideFor("lockScreen").shade ?? 0.52) * 100) + "%" }
        }
        RowLayout {
            visible: !Theme.layout.lockBackdrop
            Layout.fillWidth: true
            DashMono { section: "settings"; text: "blur strength"; Layout.preferredWidth: 160 }
            SettingSlider {
                Layout.fillWidth: true
                from: 0; to: 1; stepSize: 0.05
                value: Number(Theme.overrideFor("lockScreen").blurStrength ?? 0.85)
                onEdited: value => Theme.setOverride("lockScreen", "blurStrength", value)
            }
            DashMono { section: "settings"; text: Math.round(Number(Theme.overrideFor("lockScreen").blurStrength ?? 0.85) * 100) + "%" }
        }
        DashMono {
            section: "settings"
            Layout.fillWidth: true
            text: Theme.currentWallpaper || "Wallpaper changes in the picker update the lock screen."
            color: Theme.textOnSurfaceVariant
        }
    }
}
