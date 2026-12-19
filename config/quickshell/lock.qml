import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Services.Pam
import "components"
import "services"

ShellRoot {
    id: root
    property string status: ""
    property bool pendingSuspend: Quickshell.env("QS_LOCK_ACTION") === "suspend"

    // One transition for all outputs. Only a successful PAM result starts it.
    property real exitProgress: 0
    property bool unlocking: false
    function finishUnlock(): void {
        if (!unlocking || !session.secure) return;
        unlocking = false;
        session.locked = false;
        Qt.callLater(Qt.quit);
    }

    NumberAnimation {
        id: depart
        target: root
        property: "exitProgress"
        to: 1
        duration: Math.min(280, Theme.animationMs(165, "lockScreen"))
        easing.type: Easing.InOutCubic
        onFinished: root.finishUnlock()
    }

    function suspendWhenSecure(): void {
        if (!pendingSuspend || !session.secure) return;
        if (unlocking) {
            unlocking = false;
            depart.stop();
            exitProgress = 0;
            retry.restart();
        }
        pendingSuspend = false;
        Quickshell.execDetached(["systemctl", "suspend"]);
    }

    IpcHandler {
        target: "locker"
        function suspend(): void {
            root.pendingSuspend = true;
            root.suspendWhenSecure();
        }
    }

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
                root.unlocking = true;
                if (Theme.layout.lockMotion === 1 || !depart.duration) root.finishUnlock();
                else depart.start();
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
            root.suspendWhenSecure();
        }

        WlSessionLockSurface {
            LockView {
                id: view
                anchors.fill: parent
                exitProgress: root.exitProgress
                ready: session.secure && !root.unlocking && pam.responseRequired
                prompt: root.unlocking ? "" : root.status || (ready ? pam.message : "authenticating…")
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
