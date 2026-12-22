import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

Scope {
    id: root

    property bool centerOpen: false
    property bool dndEnabled: false
    readonly property int notificationCount: historyModel.count
    property alias historyModel: historyModel

    signal openCenterRequested()
    signal closeCenterRequested()
    signal toggleCenterRequested()

    readonly property int maxVisiblePopups: 4
    property var notificationsById: ({})
    property var _hookedNotifs: ({})
    property var _focusedReplyIds: ({})
    readonly property bool hasFocusedReply: Object.keys(_focusedReplyIds).length > 0

    ListModel {
        id: popupModel
    }

    ListModel {
        id: historyModel
    }

    function resolveTimeoutMs(n): int {
        if (!n) return 5000;
        if (n.expireTimeout === 0) return 0;
        if (n.expireTimeout > 0) return Math.round(n.expireTimeout);
        if (n.urgency === NotificationUrgency.Low) return 3000;
        if (n.urgency === NotificationUrgency.Critical) return 7000;
        return 5000;
    }

    function findIndexByNotifId(model, notifId: int): int {
        for (let i = 0; i < model.count; i++) {
            if (model.get(i).notifId === notifId) return i;
        }
        return -1;
    }

    function setReplyFocus(notifId: int, focused: bool): void {
        const key = String(notifId);
        const next = Object.assign({}, root._focusedReplyIds);
        if (focused) {
            next[key] = true;
        } else {
            delete next[key];
        }
        root._focusedReplyIds = next;
    }

    function registerNotification(n, showPopup: bool): void {
        if (!n) return;
        const id = Number(n.id);
        const now = Date.now();

        n.tracked = true;

        const nextMap = Object.assign({}, root.notificationsById);
        nextMap[id] = n;
        root.notificationsById = nextMap;

        if (!root._hookedNotifs[id]) {
            root._hookedNotifs[id] = true;
            n.closed.connect(() => root.handleNotificationClosed(id));
        }

        if (!n.transient) {
            const histIdx = findIndexByNotifId(historyModel, id);
            if (histIdx >= 0) {
                historyModel.setProperty(histIdx, "createdAt", now);
                if (histIdx > 0) {
                    historyModel.move(histIdx, 0, 1);
                }
            } else {
                historyModel.insert(0, { notifId: id, createdAt: now });
            }
        }

        const allowPopup = showPopup && !root.centerOpen && (!root.dndEnabled || n.urgency === NotificationUrgency.Critical);
        if (allowPopup) {
            const timeoutMs = resolveTimeoutMs(n);
            const popIdx = findIndexByNotifId(popupModel, id);
            if (popIdx >= 0) {
                popupModel.setProperty(popIdx, "timeoutMs", timeoutMs);
                popupModel.setProperty(popIdx, "createdAt", now);
                popupModel.setProperty(popIdx, "isClosing", false);
                popupModel.setProperty(popIdx, "closeMode", "");
                if (popIdx > 0) {
                    popupModel.move(popIdx, 0, 1);
                }
            } else {
                popupModel.insert(0, {
                    notifId: id,
                    timeoutMs: timeoutMs,
                    createdAt: now,
                    isClosing: false,
                    closeMode: ""
                });
                trimExcessPopups();
            }
        }
    }

    function trimExcessPopups(): void {
        let activeCount = 0;
        for (let i = 0; i < popupModel.count; i++) {
            if (!popupModel.get(i).isClosing) {
                activeCount++;
                if (activeCount > root.maxVisiblePopups) {
                    beginPopupClose(popupModel.get(i).notifId, "hide");
                }
            }
        }
    }

    function handleNotificationClosed(notifId: int): void {
        setReplyFocus(notifId, false);

        const popIdx = findIndexByNotifId(popupModel, notifId);
        if (popIdx >= 0) {
            popupModel.remove(popIdx);
        }

        const histIdx = findIndexByNotifId(historyModel, notifId);
        if (histIdx >= 0) {
            historyModel.remove(histIdx);
        }

        if (root.notificationsById[notifId]) {
            const nextMap = Object.assign({}, root.notificationsById);
            delete nextMap[notifId];
            root.notificationsById = nextMap;
        }
        delete root._hookedNotifs[notifId];
    }

    function beginPopupClose(notifId: int, mode: string): void {
        const idx = findIndexByNotifId(popupModel, notifId);
        if (idx < 0) return;
        if (popupModel.get(idx).isClosing) return;
        popupModel.setProperty(idx, "closeMode", mode);
        popupModel.setProperty(idx, "isClosing", true);
    }

    function finalizePopupClose(notifId: int, mode: string): void {
        setReplyFocus(notifId, false);

        const idx = findIndexByNotifId(popupModel, notifId);
        if (idx >= 0) {
            popupModel.remove(idx);
        }

        const n = root.notificationsById[notifId];
        if (!n) return;

        if (mode === "dismiss") {
            n.dismiss();
        } else if (mode === "expire" && n.transient) {
            n.expire();
        }
    }

    function dismissNotification(notifId: int): void {
        const popIdx = findIndexByNotifId(popupModel, notifId);
        if (popIdx >= 0) {
            beginPopupClose(notifId, "dismiss");
            return;
        }
        const n = root.notificationsById[notifId];
        if (n) {
            n.dismiss();
        }
    }

    function invokeNotificationAction(notifId: int, action): void {
        if (!action) return;
        const n = root.notificationsById[notifId];
        action.invoke();
        if (n && !n.resident) {
            dismissNotification(notifId);
        }
    }

    function clearAll(): void {
        // Snapshot IDs because n.dismiss() mutates trackedNotifications/models synchronously
        const ids = [];
        for (let i = 0; i < historyModel.count; i++) {
            ids.push(historyModel.get(i).notifId);
        }
        for (let i = 0; i < popupModel.count; i++) {
            const pid = popupModel.get(i).notifId;
            if (ids.indexOf(pid) === -1) {
                ids.push(pid);
            }
        }
        for (let i = 0; i < ids.length; i++) {
            const n = root.notificationsById[ids[i]];
            if (n) {
                n.dismiss();
            }
        }
    }

    function dismissLatest(): void {
        if (popupModel.count > 0) {
            beginPopupClose(popupModel.get(0).notifId, "dismiss");
            return;
        }
        if (historyModel.count > 0) {
            dismissNotification(historyModel.get(0).notifId);
        }
    }

    function toggleDnd(): void {
        root.dndEnabled = !root.dndEnabled;
    }

    onCenterOpenChanged: {
        // Hide active popups when the notification center opens so they don't overlap
        if (centerOpen && popupModel.count > 0) {
            popupModel.clear();
            root._focusedReplyIds = ({});
        }
    }

    NotificationServer {
        id: server
        keepOnReload: true
        persistenceSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        actionsSupported: true
        actionIconsSupported: true
        imageSupported: true
        inlineReplySupported: true

        onNotification: (n) => {
            root.registerNotification(n, true);
        }
    }

    Component.onCompleted: {
        const existing = server.trackedNotifications ? server.trackedNotifications.values : [];
        for (let i = 0; i < existing.length; i++) {
            root.registerNotification(existing[i], false);
        }
    }

    IpcHandler {
        target: "notifications"

        function toggle(): void {
            root.toggleCenterRequested();
        }

        function open(): void {
            root.openCenterRequested();
        }

        function close(): void {
            root.closeCenterRequested();
        }

        function clear(): void {
            root.clearAll();
        }

        function dismissLatest(): void {
            root.dismissLatest();
        }

        function toggleDnd(): void {
            root.toggleDnd();
        }

        function setDnd(enabled: bool): void {
            root.dndEnabled = enabled;
        }
    }

    NotificationPopupWindow {
        popupModel: popupModel
        notificationsById: root.notificationsById
        centerOpen: root.centerOpen
        hasFocusedReply: root.hasFocusedReply

        onCloseRequested: (notifId, mode) => root.beginPopupClose(notifId, mode)
        onFinalizeCloseRequested: (notifId, mode) => root.finalizePopupClose(notifId, mode)
        onActionInvoked: (notifId, action) => root.invokeNotificationAction(notifId, action)
        onReplyFocusChanged: (notifId, focused) => root.setReplyFocus(notifId, focused)
    }
}
