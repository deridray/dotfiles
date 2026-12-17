import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pam
import "components"

ShellRoot {
    id: root
    property string status: ""
    signal rejected()
    signal submitted()

    Component.onCompleted: {
        Quickshell.watchFiles = false;
        session.locked = true;
    }

    Timer {
        interval: 5000
        running: !session.secure
        onTriggered: Quickshell.execDetached(["notify-send", "-u", "critical", "Lock screen",
            "The compositor has not confirmed the lock. Check your session."])
    }

    function authenticate() {
        if (session.secure && !pam.active && !pam.start()) {
            status = "PAM unavailable · retrying";
            retry.restart();
        }
    }

    Timer {
        id: retry
        interval: 1200
        onTriggered: root.authenticate()
    }

    PamContext {
        id: pam
        config: "login"
        onCompleted: result => {
            if (result === PamResult.Success && session.secure) {
                session.locked = false;
                Qt.callLater(Qt.quit);
            } else {
                root.status = result === PamResult.Error ? "PAM error" : "access denied";
                root.rejected();
                retry.restart();
            }
        }
    }

    WlSessionLock {
        id: session
        onSecureStateChanged: {
            if (!secure) return;
            root.authenticate();
            if (Quickshell.env("QS_LOCK_ACTION") === "suspend")
                Quickshell.execDetached(["systemctl", "suspend"]);
        }

        WlSessionLockSurface {
            LockView {
                id: view
                anchors.fill: parent
                ready: session.secure && pam.responseRequired
                prompt: root.status || (ready ? pam.message : "authenticating…")
                onSubmit: value => {
                    if (!ready) return;
                    root.status = "";
                    pam.respond(value);
                    root.submitted();
                }
                Connections {
                    target: root
                    function onRejected() { view.reject() }
                    function onSubmitted() { view.resetInput() }
                }
            }
        }
    }
}
