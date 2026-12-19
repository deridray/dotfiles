pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

Singleton {
    id: root

    property bool dnd: false
    property bool panelOpen: false

    // Arrays of wrapper objects:
    // { id, notification, timeStr, syncKey, hovered, deadlineMs }
    property var history: []
    property var activeToasts: []

    readonly property int count: history.length
    readonly property bool hasNotifications: count > 0

    NotificationServer {
        id: server
        keepOnReload: true
        persistenceSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: false
        bodyImagesSupported: true
        actionsSupported: true
        actionIconsSupported: true
        imageSupported: true
        inlineReplySupported: true
        extraHints: ["value", "x-canonical-private-synchronous"]

        onNotification: notif => root.handleIncoming(notif)
    }

    function computeDurationMs(notif: Notification): int {
        if (!notif) return 5000;
        if (notif.urgency === NotificationUrgency.Critical || notif.resident) return 0;
        if (notif.expireTimeout === 0) return 0;
        if (notif.expireTimeout < 0) return 5000;
        return notif.expireTimeout > 60
            ? Math.round(notif.expireTimeout)
            : Math.round(notif.expireTimeout * 1000);
    }

    function handleIncoming(notif: Notification): void {
        if (!notif) return;
        notif.tracked = true;

        const hints = notif.hints || ({});
        const syncKey = hints["x-canonical-private-synchronous"]
            ? String(hints["x-canonical-private-synchronous"])
            : "";

        const nowMs = Date.now();
        const dur = computeDurationMs(notif);
        const entry = {
            id: notif.id,
            notification: notif,
            timeStr: Qt.formatDateTime(new Date(nowMs), "HH:mm"),
            syncKey: syncKey,
            hovered: false,
            deadlineMs: dur > 0 ? (nowMs + dur) : 0
        };

        notif.closed.connect(reason => {
            root.removeById(entry.id);
        });

        // Persistent history (skip transient OSD notifications like volume/brightness)
        if (!notif.transient) {
            let nextHist = history.filter(item => {
                if (item.id === entry.id) return false;
                if (syncKey && item.syncKey === syncKey) {
                    if (item.notification) item.notification.dismiss();
                    return false;
                }
                return true;
            });
            nextHist.unshift(entry);
            if (nextHist.length > 50) {
                const removed = nextHist.slice(50);
                nextHist = nextHist.slice(0, 50);
                for (let i = 0; i < removed.length; i++) {
                    if (removed[i].notification) removed[i].notification.dismiss();
                }
            }
            history = nextHist;
        }

        // Floating toast (suppressed during DND except Critical)
        if (!dnd || notif.urgency === NotificationUrgency.Critical) {
            let nextToasts = activeToasts.filter(item => {
                if (item.id === entry.id) return false;
                if (syncKey && item.syncKey === syncKey) return false;
                return true;
            });
            nextToasts.unshift(entry);
            if (nextToasts.length > 5) {
                nextToasts = nextToasts.slice(0, 5);
            }
            activeToasts = nextToasts;
        }
    }

    function removeById(id: int): void {
        history = history.filter(item => item.id !== id);
        activeToasts = activeToasts.filter(item => item.id !== id);
    }

    function dismissNotification(id: int): void {
        const target = history.find(item => item.id === id) || activeToasts.find(item => item.id === id);
        removeById(id);
        if (target && target.notification) {
            target.notification.dismiss();
        }
    }

    function closeToast(id: int): void {
        const target = activeToasts.find(item => item.id === id);
        activeToasts = activeToasts.filter(item => item.id !== id);
        if (target && target.notification && target.notification.transient) {
            target.notification.expire();
        }
    }

    // Only the expiry timer reads these fields. Replacing the model here
    // destroys the hovered delegate and restarts its entrance animation.
    function setToastHovered(item: var, hovered: bool): void {
        if (!item || item.hovered === hovered) return;
        item.hovered = hovered;
        if (!hovered && item.deadlineMs > 0)
            item.deadlineMs = Date.now() + computeDurationMs(item.notification);
        scheduleExpiry();
    }

    function clearAll(): void {
        const snapshot = history.slice();
        history = [];
        activeToasts = [];
        for (let i = 0; i < snapshot.length; i++) {
            if (snapshot[i].notification) {
                snapshot[i].notification.dismiss();
            }
        }
    }

    function toggleDnd(): void {
        dnd = !dnd;
        if (dnd) {
            activeToasts = activeToasts.filter(item =>
                item.notification && item.notification.urgency === NotificationUrgency.Critical
            );
        }
    }

    function togglePanel(): void {
        panelOpen = !panelOpen;
        if (panelOpen) ControlService.close();
    }

    onActiveToastsChanged: scheduleExpiry()

    function scheduleExpiry(): void {
        let next = Infinity;
        for (const item of activeToasts) {
            if (!item.hovered && item.deadlineMs > 0)
                next = Math.min(next, item.deadlineMs);
        }
        if (next === Infinity) {
            expireTimer.stop();
            return;
        }
        expireTimer.interval = Math.max(1, next - Date.now());
        expireTimer.restart();
    }

    Timer {
        id: expireTimer
        onTriggered: {
            const now = Date.now();
            const expired = root.activeToasts.filter(item =>
                !item.hovered && item.deadlineMs > 0 && item.deadlineMs <= now);
            if (!expired.length) root.scheduleExpiry();
            else root.activeToasts = root.activeToasts.filter(item => !expired.includes(item));
            for (const item of expired)
                if (item.notification?.transient) item.notification.expire();
        }
    }

    IpcHandler {
        target: "notifications"
        function togglePanel(): void { root.togglePanel(); }
        function toggleDnd(): void { root.toggleDnd(); }
        function clearAll(): void { root.clearAll(); }
    }
}
