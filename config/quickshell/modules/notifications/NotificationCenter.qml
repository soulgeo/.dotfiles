import QtQuick
import QtQuick.Layouts
import "../../components"
import "../../themes"

Item {
    id: root

    required property var historyModel
    required property var notificationsById
    required property bool dndEnabled
    property bool isActive: false

    signal backRequested()
    signal closeRequested()
    signal clearAllRequested()
    signal toggleDndRequested()
    signal dismissNotificationRequested(int notifId)
    signal invokeActionRequested(int notifId, var action)

    property real nowMs: Date.now()
    property bool hasFocusedReply: false

    readonly property int maxCardHeight: 540
    readonly property int minCardHeight: 220
    readonly property int headerBlockHeight: 46
    readonly property int contentPadding: 14

    readonly property real desiredWidth: 380
    readonly property real desiredHeight: {
        const listH = root.historyModel && root.historyModel.count > 0
            ? Math.max(120, historyList.contentHeight)
            : 120;
        const desired = root.contentPadding * 2 + root.headerBlockHeight + 12 + listH;
        return Math.min(root.maxCardHeight, Math.max(root.minCardHeight, desired));
    }

    function onActivated(): void {
        root.nowMs = Date.now();
        root.hasFocusedReply = false;
    }

    function handleKey(event): void {
        if (root.hasFocusedReply) return;
        if (event.key === Qt.Key_Q) {
            root.closeRequested();
            event.accepted = true;
        } else if (event.key === Qt.Key_Backspace) {
            root.backRequested();
            event.accepted = true;
        } else if (event.key === Qt.Key_D) {
            root.toggleDndRequested();
            event.accepted = true;
        } else if (event.key === Qt.Key_C) {
            root.clearAllRequested();
            event.accepted = true;
        }
    }

    onIsActiveChanged: {
        if (isActive) {
            onActivated();
        } else {
            root.hasFocusedReply = false;
        }
    }

    Timer {
        interval: 30000
        running: root.isActive
        repeat: true
        onTriggered: root.nowMs = Date.now()
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: root.contentPadding
        spacing: 12

        SubmenuHeader {
            title: "Notifications"
            onBackRequested: root.backRequested()

            IconButton {
                icon: root.dndEnabled ? "󰪑" : "󰂜"
                bordered: true
                active: root.dndEnabled
                onClicked: root.toggleDndRequested()
            }

            // Clear all button
            Rectangle {
                enabled: root.historyModel && root.historyModel.count > 0
                opacity: enabled ? 1.0 : 0.4
                Layout.preferredWidth: clearRow.implicitWidth + 14
                Layout.preferredHeight: 28
                radius: 0
                color: (enabled && clearMouse.containsMouse) ? Theme.accent_dim : Theme.bg2
                border.width: 1
                border.color: (enabled && clearMouse.containsMouse) ? Theme.accent : Theme.grey

                Behavior on color {
                    ColorAnimation {
                        duration: 120
                    }
                }

                Behavior on border.color {
                    ColorAnimation {
                        duration: 120
                    }
                }

                RowLayout {
                    id: clearRow
                    anchors.centerIn: parent
                    spacing: 5

                    Text {
                        text: "󰎟"
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 13
                        color: Theme.fg
                    }

                    Text {
                        text: "Clear"
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        color: Theme.fg
                    }
                }

                MouseArea {
                    id: clearMouse
                    anchors.fill: parent
                    enabled: parent.enabled
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.clearAllRequested()
                }
            }
        }

        // Notification history list
        ListView {
            id: historyList
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 8
            boundsBehavior: Flickable.StopAtBounds

            model: root.historyModel

            delegate: NotificationCard {
                id: historyCard
                required property int notifId
                required property real createdAt

                width: historyList.width
                notification: root.notificationsById[notifId] ?? null
                isPopup: false
                createdAt: historyCard.createdAt
                nowMs: root.nowMs

                onDismissRequested: root.dismissNotificationRequested(notifId)
                onActionInvoked: (action) => root.invokeActionRequested(notifId, action)
                onReplyFocusChanged: (focused) => root.hasFocusedReply = focused
            }

            EmptyState {
                visible: !root.historyModel || root.historyModel.count === 0
                stateHeight: 110
                icon: root.dndEnabled ? "󰪑" : "󰂜"
                iconColor: root.dndEnabled ? Theme.accent : Theme.grey
                message: root.dndEnabled ? "Do not disturb" : "No notifications"
            }
        }
    }
}
