import QtQuick
import QtQuick.Layouts
import "../../components"
import "../notifications"
import "internet"
import "../../utils/format.js" as Format

BaseOverlay {
    id: root

    required property var notifications
    required property var updates
    required property var networkService
    required property var brightnessService

    readonly property var netService: networkService

    property string activeView: "main"
    property bool viewSwitchAnimating: false

    cardWidth: {
        if (activeView === "internet") return internetMenu.desiredWidth;
        if (activeView === "notifications") return notificationsMenu.desiredWidth;
        return 380;
    }

    cardHeight: {
        if (activeView === "internet") return internetMenu.desiredHeight;
        if (activeView === "notifications") return notificationsMenu.desiredHeight;
        return mainColumn.implicitHeight + mainColumn.anchors.margins * 2;
    }

    Behavior on cardWidth {
        enabled: root.isOpen
        NumberAnimation {
            duration: 120
            easing.type: Easing.OutCubic
        }
    }

    Behavior on cardHeight {
        enabled: root.isOpen && root.viewSwitchAnimating
        NumberAnimation {
            duration: 120
            easing.type: Easing.OutCubic
        }
    }

    Timer {
        id: viewSwitchTimer
        interval: 140
        repeat: false
        onTriggered: root.viewSwitchAnimating = false
    }

    onActiveViewChanged: {
        root.viewSwitchAnimating = true;
        viewSwitchTimer.restart();
    }

    function openTo(viewName: string): void {
        const target = (viewName === "internet" || viewName === "notifications") ? viewName : "main";
        if (target !== "internet") {
            internetMenu.resetTransientState();
        }
        root.activeView = target;
        if (target === "internet") {
            internetMenu.onActivated();
        } else if (target === "notifications") {
            notificationsMenu.onActivated();
        }
        root.card.forceActiveFocus();
    }

    function goToMain(): void {
        internetMenu.resetTransientState();
        root.activeView = "main";
        root.card.forceActiveFocus();
    }

    onIsOpenChanged: {
        if (isOpen) {
            netService.refresh();
            brightnessService.refresh();
            if (activeView === "internet") {
                internetMenu.onActivated();
            } else if (activeView === "notifications") {
                notificationsMenu.onActivated();
            }
        } else {
            root.viewSwitchAnimating = false;
            viewSwitchTimer.stop();
        }
    }

    onVisibleChanged: {
        if (!visible) {
            Qt.callLater(() => {
                if (!root.visible && !root.isOpen) {
                    root.activeView = "main";
                    root.viewSwitchAnimating = false;
                    viewSwitchTimer.stop();
                    audioOutputPicker.expanded = false;
                    internetMenu.resetTransientState();
                }
            });
        }
    }

    onKeyPressed: (event) => {
        if (root.activeView === "internet") {
            internetMenu.handleKey(event);
        } else if (root.activeView === "notifications") {
            notificationsMenu.handleKey(event);
        } else if (event.key === Qt.Key_Q) {
            root.closeRequested();
            event.accepted = true;
        }
    }

    Item {
        anchors.fill: parent
        clip: true

        // Main Settings View
        Item {
            id: mainView
            anchors.fill: parent
            visible: root.activeView === "main"

            ColumnLayout {
                id: mainColumn
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 20
                spacing: 22

                BrightnessSection {
                    Layout.fillWidth: true
                    brightnessService: root.brightnessService
                }

                VolumeSection {
                    Layout.fillWidth: true
                }

                AudioOutputPicker {
                    id: audioOutputPicker
                    Layout.fillWidth: true
                }

                // Internet, Notifications & Updates quick action tiles
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    QuickActionTile {
                        title: "Internet"
                        icon: {
                            if (!netService.internetEnabled) {
                                return netService.wifiAvailable ? "󰤭" : "󰖪";
                            }
                            if (netService.connectionType === "ethernet") {
                                return "󰈀";
                            }
                            if (netService.connectionType === "wifi") {
                                return Format.wifiSignalIcon(netService.activeConnection.signal, false);
                            }
                            return "󰤯";
                        }
                        active: netService.internetEnabled
                        badgeText: ""
                        onToggleClicked: netService.toggleInternet()
                        onMenuClicked: root.openTo("internet")
                    }

                    QuickActionTile {
                        title: "Notifications"
                        icon: root.notifications.dndEnabled ? "󰪑" : "󰂜"
                        active: !root.notifications.dndEnabled
                        badgeText: root.notifications.notificationCount > 0
                            ? String(root.notifications.notificationCount)
                            : ""
                        onToggleClicked: root.notifications.toggleDnd()
                        onMenuClicked: root.openTo("notifications")
                    }

                    QuickActionTile {
                        title: "Updates"
                        icon: "󰓦"
                        active: root.updates.enabled
                        onToggleClicked: root.updates.toggleEnabled()
                        onMenuClicked: root.openTo("updates")
                    }
                }
            }
        }

        // Internet Submenu
        InternetMenu {
            id: internetMenu
            anchors.fill: parent
            visible: root.activeView === "internet"
            isActive: root.isOpen && root.activeView === "internet"
            networkService: netService

            onBackRequested: root.goToMain()
            onCloseRequested: root.closeRequested()
        }

        // Notifications Submenu
        NotificationCenter {
            id: notificationsMenu
            anchors.fill: parent
            visible: root.activeView === "notifications"
            isActive: root.isOpen && root.activeView === "notifications"
            historyModel: root.notifications.historyModel
            notificationsById: root.notifications.notificationsById
            dndEnabled: root.notifications.dndEnabled

            onBackRequested: root.goToMain()
            onCloseRequested: root.closeRequested()
            onClearAllRequested: root.notifications.clearAll()
            onToggleDndRequested: root.notifications.toggleDnd()
            onDismissNotificationRequested: (notifId) => root.notifications.dismissNotification(notifId)
            onInvokeActionRequested: (notifId, action) => root.notifications.invokeNotificationAction(notifId, action)
        }
    }
}
