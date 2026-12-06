import QtQuick
import QtQuick.Layouts
import "../themes"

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

        // Header bar: Back arrow + Title + count + DND toggle + Clear all
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                // Back button to Settings main view
                Rectangle {
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28
                    radius: 0
                    color: backMouse.containsMouse ? Theme.bg2 : "transparent"
                    border.width: 1
                    border.color: backMouse.containsMouse ? Theme.fg : Theme.bg2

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

                    Text {
                        anchors.centerIn: parent
                        text: "󰁍"
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 14
                        color: backMouse.containsMouse ? Theme.fg : Theme.grey

                        Behavior on color {
                            ColorAnimation {
                                duration: 120
                            }
                        }
                    }

                    MouseArea {
                        id: backMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.backRequested()
                    }
                }

                Text {
                    text: "Notifications"
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    color: Theme.fg
                    verticalAlignment: Text.AlignVCenter
                }

                Rectangle {
                    visible: root.historyModel && root.historyModel.count > 0
                    Layout.preferredWidth: countText.implicitWidth + 10
                    Layout.preferredHeight: 18
                    radius: 0
                    color: Theme.bg2
                    border.width: 1
                    border.color: Theme.accent_dim

                    Text {
                        id: countText
                        anchors.centerIn: parent
                        text: root.historyModel ? String(root.historyModel.count) : "0"
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                        color: Theme.accent
                    }
                }

                Item {
                    Layout.fillWidth: true
                }

                // Do Not Disturb toggle button
                Rectangle {
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28
                    radius: 0
                    color: root.dndEnabled
                        ? Theme.accent_dim
                        : (dndMouse.containsMouse ? Theme.bg2 : "transparent")
                    border.width: 1
                    border.color: root.dndEnabled
                        ? Theme.accent
                        : (dndMouse.containsMouse ? Theme.fg : Theme.bg2)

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

                    Text {
                        anchors.centerIn: parent
                        text: root.dndEnabled ? "󰪑" : "󰂜"
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 14
                        color: root.dndEnabled
                            ? Theme.fg
                            : (dndMouse.containsMouse ? Theme.fg : Theme.grey)

                        Behavior on color {
                            ColorAnimation {
                                duration: 120
                            }
                        }
                    }

                    MouseArea {
                        id: dndMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.toggleDndRequested()
                    }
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

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Theme.bg2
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

            // Empty state matching AppLauncherTab & ThemeSwitcherTab
            Item {
                anchors.centerIn: parent
                width: parent.width
                height: 110
                visible: !root.historyModel || root.historyModel.count === 0

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 8

                    Text {
                        text: root.dndEnabled ? "󰪑" : "󰂜"
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 28
                        color: root.dndEnabled ? Theme.accent : Theme.grey
                        Layout.alignment: Qt.AlignHCenter
                    }

                    Text {
                        text: root.dndEnabled ? "Do not disturb" : "No notifications"
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 13
                        color: Theme.grey
                        Layout.alignment: Qt.AlignHCenter
                    }
                }
            }
        }
    }
}
