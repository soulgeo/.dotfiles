pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../../../components"
import "../../../themes"

Item {
    id: root

    required property var networkService
    property bool isActive: false

    signal backRequested()
    signal closeRequested()

    property string expandedSsid: ""
    property bool showPassword: false
    property string passwordText: ""
    property bool inputFocused: false

    readonly property int contentPadding: 14
    readonly property int maxCardHeight: 540
    readonly property int minCardHeight: 240
    readonly property real desiredWidth: 380

    readonly property real desiredHeight: {
        const svc = root.networkService;
        const headerH = 44;
        const infoH = infoCard.implicitHeight;
        const errH = errorBanner.visible ? (errorBanner.implicitHeight + 10) : 0;
        let wifiSectionH = 0;
        if (svc && svc.wifiAvailable) {
            const listH = !svc.wifiEnabled
                ? 110
                : (svc.wifiNetworks.length > 0 ? Math.min(240, Math.max(90, wifiList.contentHeight)) : 100);
            wifiSectionH = 10 + 28 + 8 + listH;
        }
        const total = root.contentPadding * 2 + headerH + 10 + errH + infoH + wifiSectionH;
        return Math.min(root.maxCardHeight, Math.max(root.minCardHeight, total));
    }

    function resetTransientState(): void {
        expandedSsid = "";
        passwordText = "";
        showPassword = false;
        inputFocused = false;
    }

    function onActivated(): void {
        if (networkService) {
            networkService.actionError = "";
            networkService.refresh();
            if (networkService.wifiAvailable && networkService.wifiEnabled) {
                networkService.scanWifi();
            }
        }
    }

    function handleKey(event): void {
        if (inputFocused) return;
        if (event.key === Qt.Key_Q) {
            root.closeRequested();
            event.accepted = true;
        } else if (event.key === Qt.Key_Backspace) {
            root.backRequested();
            event.accepted = true;
        } else if (event.key === Qt.Key_R && networkService) {
            if (networkService.wifiAvailable && networkService.wifiEnabled) {
                networkService.scanWifi();
            } else {
                networkService.refresh();
            }
            event.accepted = true;
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: root.contentPadding
        spacing: 10

        SubmenuHeader {
            title: "Internet"
            onBackRequested: root.backRequested()

            statusContent: [
                Rectangle {
                    id: statusBadge
                    readonly property bool online: root.networkService ? root.networkService.isOnline : false
                    Layout.preferredWidth: statusTagText.implicitWidth + 10
                    Layout.preferredHeight: 18
                    radius: 0
                    color: Theme.bg2
                    border.width: 1
                    border.color: statusBadge.online ? Theme.success : Theme.grey

                    Text {
                        id: statusTagText
                        anchors.centerIn: parent
                        text: root.networkService ? root.networkService.statusLabel : "Unknown"
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                        color: statusBadge.online ? Theme.success : Theme.grey
                    }
                }
            ]

            IconButton {
                icon: "󰑓"
                bordered: true
                spinning: root.networkService ? (root.networkService.scanning || root.networkService.refreshing) : false
                spinActive: root.isActive
                onClicked: {
                    if (!root.networkService) return;
                    if (root.networkService.wifiAvailable && root.networkService.wifiEnabled) {
                        root.networkService.scanWifi();
                    } else {
                        root.networkService.refresh();
                    }
                }
            }

            // Wi-Fi Radio Toggle (shown when Wi-Fi adapter exists)
            Rectangle {
                id: wifiToggleBtn
                visible: root.networkService ? root.networkService.wifiAvailable : false
                readonly property bool wifiOn: root.networkService ? root.networkService.wifiEnabled : false
                Layout.preferredWidth: wifiToggleRow.implicitWidth + 14
                Layout.preferredHeight: 28
                radius: 0
                color: wifiToggleBtn.wifiOn
                    ? (wifiToggleMouse.containsMouse ? Theme.accent : Theme.accent_dim)
                    : (wifiToggleMouse.containsMouse ? Theme.bg2 : "transparent")
                border.width: 1
                border.color: wifiToggleBtn.wifiOn ? Theme.accent : (wifiToggleMouse.containsMouse ? Theme.fg : Theme.grey)

                Behavior on color {
                    ColorAnimation { duration: 120 }
                }
                Behavior on border.color {
                    ColorAnimation { duration: 120 }
                }

                RowLayout {
                    id: wifiToggleRow
                    anchors.centerIn: parent
                    spacing: 5

                    Text {
                        text: wifiToggleBtn.wifiOn ? "󰤨" : "󰤭"
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 13
                        color: Theme.fg
                    }

                    Text {
                        text: wifiToggleBtn.wifiOn ? "On" : "Off"
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        color: Theme.fg
                    }
                }

                MouseArea {
                    id: wifiToggleMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.networkService) {
                            root.networkService.setWifiEnabled(!root.networkService.wifiEnabled);
                        }
                    }
                }
            }
        }

        // Action error banner (e.g., wrong passphrase or polkit refusal)
        Rectangle {
            id: errorBanner
            visible: root.networkService ? (root.networkService.actionError !== "") : false
            Layout.fillWidth: true
            implicitHeight: errRow.implicitHeight + 12
            radius: 0
            color: Theme.bg2
            border.width: 1
            border.color: Theme.red

            RowLayout {
                id: errRow
                anchors.fill: parent
                anchors.margins: 6
                spacing: 8

                Text {
                    text: "󰀦"
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 13
                    color: Theme.red
                }

                Text {
                    text: root.networkService ? root.networkService.actionError : ""
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 11
                    color: Theme.fg
                    wrapMode: Text.Wrap
                    Layout.fillWidth: true
                }

                Text {
                    text: "󰅖"
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 12
                    color: errCloseMouse.containsMouse ? Theme.fg : Theme.grey

                    MouseArea {
                        id: errCloseMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (root.networkService) root.networkService.actionError = "";
                        }
                    }
                }
            }
        }

        ConnectionInfoCard {
            id: infoCard
            Layout.fillWidth: true
            networkService: root.networkService
        }

        // Wi-Fi Section (shown when a Wi-Fi adapter is available)
        ColumnLayout {
            visible: root.networkService ? root.networkService.wifiAvailable : false
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 24
                spacing: 8

                Text {
                    text: "Wi-Fi Networks"
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    color: Theme.fg
                }

                Rectangle {
                    visible: root.networkService && root.networkService.wifiEnabled && root.networkService.wifiNetworks.length > 0
                    Layout.preferredWidth: wifiCountText.implicitWidth + 10
                    Layout.preferredHeight: 16
                    radius: 0
                    color: Theme.bg2
                    border.width: 1
                    border.color: Theme.accent_dim

                    Text {
                        id: wifiCountText
                        anchors.centerIn: parent
                        text: root.networkService ? String(root.networkService.wifiNetworks.length) : "0"
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 9
                        font.weight: Font.DemiBold
                        color: Theme.accent
                    }
                }

                Item { Layout.fillWidth: true }

                Text {
                    visible: root.networkService ? root.networkService.scanning : false
                    text: "Scanning..."
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 10
                    color: Theme.accent
                }
            }

            WifiDisabledState {
                visible: root.networkService ? !root.networkService.wifiEnabled : false
                Layout.fillWidth: true
                Layout.fillHeight: true
                onEnableRequested: {
                    if (root.networkService) root.networkService.setWifiEnabled(true);
                }
            }

            // Available Wi-Fi Networks List
            ListView {
                id: wifiList
                visible: root.networkService ? root.networkService.wifiEnabled : false
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 6
                boundsBehavior: Flickable.StopAtBounds

                model: root.networkService ? root.networkService.wifiNetworks : []

                delegate: WifiNetworkCard {
                    required property var modelData
                    width: wifiList.width
                    isExpanded: root.expandedSsid === modelData.ssid
                    isConnecting: root.networkService && root.networkService.connectingSsid === modelData.ssid
                    showPassword: root.showPassword
                    passwordText: root.passwordText

                    onToggleExpanded: {
                        if (root.expandedSsid === modelData.ssid) {
                            root.resetTransientState();
                        } else {
                            root.expandedSsid = modelData.ssid;
                            root.passwordText = "";
                            root.showPassword = false;
                        }
                    }
                    onToggleShowPassword: root.showPassword = !root.showPassword
                    onPasswordEdited: (text) => root.passwordText = text
                    onInputFocusChanged: (focused) => root.inputFocused = focused
                    onConnectRequested: (ssid, passphrase, security) => {
                        if (root.networkService) {
                            root.networkService.connectWifi(ssid, passphrase, security);
                        }
                    }
                    onDisconnectRequested: {
                        if (root.networkService) {
                            root.networkService.disconnectWifi();
                        }
                    }
                    onForgetRequested: (ssid) => {
                        if (root.networkService) {
                            root.networkService.forgetWifi(ssid);
                            root.resetTransientState();
                        }
                    }
                }

                EmptyState {
                    visible: root.networkService && root.networkService.wifiEnabled && root.networkService.wifiNetworks.length === 0
                    stateHeight: 90
                    spacing: 6
                    iconSize: 22
                    textSize: 11
                    icon: root.networkService && root.networkService.scanning ? "󰑓" : "󰤯"
                    message: root.networkService && root.networkService.scanning
                        ? "Scanning for networks..."
                        : "No Wi-Fi networks found"
                }
            }
        }
    }
}
