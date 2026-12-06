import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Notifications
import "../themes"

Scope {
    id: root

    property bool centerOpen: false
    property bool dndEnabled: false
    readonly property int notificationCount: historyModel.count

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
        if (n.expireTimeout > 0) return Math.round(n.expireTimeout * 1000);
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

    // Floating toast popups inside a fixed-size, input-masked PanelWindow
    // so animations run purely as GPU transforms with zero Wayland surface resizes.
    PanelWindow {
        id: popupWindow

        anchors.top: true
        anchors.bottom: true
        anchors.right: true
        margins.top: 46
        margins.bottom: 10
        margins.right: 0

        implicitWidth: 390
        visible: !root.centerOpen && popupModel.count > 0
        color: "transparent"

        Item {
            id: popupMaskTarget
            x: popupList.x
            y: popupList.y
            width: popupList.width
            height: Math.max(0, popupList.contentHeight)
        }

        mask: Region {
            item: popupMaskTarget
        }

        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.hasFocusedReply ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        ListView {
            id: popupList
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.right: parent.right
            anchors.rightMargin: 10
            width: 380
            spacing: 10
            interactive: false
            clip: false
            boundsBehavior: Flickable.StopAtBounds
            model: popupModel

            displaced: Transition {
                NumberAnimation {
                    property: "y"
                    duration: 180
                    easing.type: Easing.OutCubic
                }
            }

            delegate: Item {
                id: popupSlot
                required property int notifId
                required property int timeoutMs
                required property real createdAt
                required property bool isClosing
                required property string closeMode

                property bool entered: false
                readonly property bool showing: entered && !isClosing

                width: popupList.width
                height: popupCard.implicitHeight

                onIsClosingChanged: {
                    if (isClosing && !entered) {
                        Qt.callLater(() => root.finalizePopupClose(popupSlot.notifId, popupSlot.closeMode));
                    }
                }

                Component.onCompleted: {
                    Qt.callLater(() => {
                        if (!popupSlot.isClosing) {
                            popupSlot.entered = true;
                        }
                    });
                }

                NotificationCard {
                    id: popupCard
                    width: parent.width
                    notification: root.notificationsById[popupSlot.notifId] ?? null
                    isPopup: true
                    createdAt: popupSlot.createdAt
                    timeoutMs: popupSlot.timeoutMs
                    isClosing: popupSlot.isClosing
                    visible: notification !== null

                    opacity: popupSlot.showing ? 1.0 : 0.0
                    transform: Translate {
                        x: popupSlot.showing ? 0 : (popupCard.width + 24)
                        Behavior on x {
                            NumberAnimation {
                                duration: 200
                                easing.type: Easing.OutCubic
                                onRunningChanged: {
                                    if (!running && popupSlot.isClosing) {
                                        root.finalizePopupClose(popupSlot.notifId, popupSlot.closeMode);
                                    }
                                }
                            }
                        }
                    }

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 180
                            easing.type: Easing.OutCubic
                        }
                    }

                    onDismissRequested: root.beginPopupClose(popupSlot.notifId, "dismiss")
                    onExpireRequested: root.beginPopupClose(popupSlot.notifId, "expire")
                    onActionInvoked: (action) => root.invokeNotificationAction(popupSlot.notifId, action)
                    onReplyFocusChanged: (focused) => root.setReplyFocus(popupSlot.notifId, focused)
                }
            }
        }
    }

    // Notification Center overlay (BaseOverlay matching Settings & Power overlays)
    NotificationCenter {
        id: notificationCenter
        isOpen: root.centerOpen
        historyModel: historyModel
        notificationsById: root.notificationsById
        dndEnabled: root.dndEnabled

        onCloseRequested: root.closeCenterRequested()
        onClearAllRequested: root.clearAll()
        onToggleDndRequested: root.toggleDnd()
        onDismissNotificationRequested: (notifId) => root.dismissNotification(notifId)
        onInvokeActionRequested: (notifId, action) => root.invokeNotificationAction(notifId, action)
    }
}
