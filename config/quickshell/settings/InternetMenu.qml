pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../themes"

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

    function signalIcon(signal: int, secured: bool): string {
        if (signal >= 75) return secured ? "󰤪" : "󰤨";
        if (signal >= 50) return secured ? "󰤧" : "󰤥";
        if (signal >= 25) return secured ? "󰤤" : "󰤢";
        return secured ? "󰤡" : "󰤟";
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

    readonly property var detailRows: {
        const conn = root.networkService ? root.networkService.activeConnection : null;
        if (!conn) return [];
        const rows = [
            { label: "IPv4", value: conn.ipAddress || "—" },
            { label: "Gateway", value: conn.gateway || "—" },
            { label: "DNS", value: conn.dns || "—" },
            { label: "Speed", value: conn.linkSpeed || "—" },
            { label: "MAC", value: conn.macAddress || "—" }
        ];
        if (conn.type === "wifi") {
            if (conn.frequency) rows.push({ label: "Band", value: conn.frequency });
            if (conn.security) rows.push({ label: "Security", value: conn.security });
            if (conn.signal > 0) rows.push({ label: "Signal", value: `${conn.signal}%` });
        } else if (conn.driver && conn.driver !== "—") {
            rows.push({ label: "Driver", value: conn.driver });
        }
        return rows;
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: root.contentPadding
        spacing: 10

        // Header bar: Back arrow + Title + Status + Refresh/Wi-Fi controls
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                // Back button
                Rectangle {
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28
                    radius: 0
                    color: backMouse.containsMouse ? Theme.bg2 : "transparent"
                    border.width: 1
                    border.color: backMouse.containsMouse ? Theme.fg : Theme.bg2

                    Behavior on color {
                        ColorAnimation { duration: 120 }
                    }
                    Behavior on border.color {
                        ColorAnimation { duration: 120 }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "󰁍"
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 14
                        color: backMouse.containsMouse ? Theme.fg : Theme.grey

                        Behavior on color {
                            ColorAnimation { duration: 120 }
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
                    text: "Internet"
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    color: Theme.fg
                    verticalAlignment: Text.AlignVCenter
                }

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

                Item { Layout.fillWidth: true }

                // Scan / Refresh button
                Rectangle {
                    id: scanBtn
                    readonly property bool busy: root.networkService ? (root.networkService.scanning || root.networkService.refreshing) : false
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28
                    radius: 0
                    color: refreshMouse.containsMouse ? Theme.bg2 : "transparent"
                    border.width: 1
                    border.color: refreshMouse.containsMouse ? Theme.fg : Theme.bg2

                    Behavior on color {
                        ColorAnimation { duration: 120 }
                    }
                    Behavior on border.color {
                        ColorAnimation { duration: 120 }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "󰑓"
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 14
                        color: scanBtn.busy ? Theme.accent : (refreshMouse.containsMouse ? Theme.fg : Theme.grey)

                        RotationAnimation on rotation {
                            running: root.isActive && scanBtn.busy
                            from: 0
                            to: 360
                            duration: 900
                            loops: Animation.Infinite
                        }
                    }

                    MouseArea {
                        id: refreshMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (!root.networkService) return;
                            if (root.networkService.wifiAvailable && root.networkService.wifiEnabled) {
                                root.networkService.scanWifi();
                            } else {
                                root.networkService.refresh();
                            }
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

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Theme.bg2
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

        // Current Connection Information Card
        Rectangle {
            id: infoCard
            Layout.fillWidth: true
            implicitHeight: infoColumn.implicitHeight + 20
            radius: 0
            color: Theme.bg2
            border.width: 1
            border.color: (root.networkService && root.networkService.isOnline) ? Theme.accent_dim : Theme.grey

            ColumnLayout {
                id: infoColumn
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 10
                spacing: 10

                // Summary header row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Rectangle {
                        Layout.preferredWidth: 32
                        Layout.preferredHeight: 32
                        radius: 0
                        color: Theme.bg
                        border.width: 1
                        border.color: (root.networkService && root.networkService.isOnline) ? Theme.accent : Theme.grey

                        Text {
                            anchors.centerIn: parent
                            readonly property var conn: root.networkService ? root.networkService.activeConnection : null
                            text: {
                                if (!conn || conn.type === "none") return "󰤭";
                                if (conn.type === "ethernet") return "󰈀";
                                return root.signalIcon(conn.signal || 0, false);
                            }
                            font.family: "JetBrainsMono Nerd Font Propo"
                            font.pixelSize: 17
                            color: (root.networkService && root.networkService.isOnline) ? Theme.accent : Theme.grey
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Text {
                                text: root.networkService ? root.networkService.activeConnection.name : "Not Connected"
                                font.family: "JetBrainsMono Nerd Font Propo"
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                                color: Theme.fg
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }

                            Rectangle {
                                id: ifaceBadge
                                readonly property string iface: root.networkService ? (root.networkService.activeConnection.interfaceName || "") : ""
                                visible: iface !== ""
                                Layout.preferredWidth: ifaceLabel.implicitWidth + 8
                                Layout.preferredHeight: 16
                                radius: 0
                                color: Theme.bg
                                border.width: 1
                                border.color: Theme.grey

                                Text {
                                    id: ifaceLabel
                                    anchors.centerIn: parent
                                    text: ifaceBadge.iface
                                    font.family: "JetBrainsMono Nerd Font Propo"
                                    font.pixelSize: 9
                                    color: Theme.grey
                                }
                            }
                        }

                        Text {
                            readonly property var conn: root.networkService ? root.networkService.activeConnection : null
                            text: {
                                if (!conn) return "";
                                if (conn.vendorModel) return conn.vendorModel;
                                if (conn.type === "wifi") return "Wireless Connection";
                                if (conn.type === "ethernet") return "Wired Connection";
                                return "No active network link";
                            }
                            font.family: "JetBrainsMono Nerd Font Propo"
                            font.pixelSize: 10
                            color: Theme.grey
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    color: Theme.bg
                }

                // Connection details grid
                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 12
                    rowSpacing: 4

                    Repeater {
                        model: root.detailRows

                        RowLayout {
                            id: detailRow
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.preferredWidth: 0
                            spacing: 6

                            Text {
                                text: detailRow.modelData.label + ":"
                                font.family: "JetBrainsMono Nerd Font Propo"
                                font.pixelSize: 10
                                color: Theme.grey
                            }

                            Text {
                                text: detailRow.modelData.value
                                font.family: "JetBrainsMono Nerd Font Propo"
                                font.pixelSize: 10
                                font.weight: Font.Medium
                                color: Theme.fg
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }
                    }
                }
            }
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

            // Wi-Fi Disabled empty state
            Rectangle {
                visible: root.networkService ? !root.networkService.wifiEnabled : false
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 100
                radius: 0
                color: Theme.bg2
                border.width: 1
                border.color: Theme.grey

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 10

                    Text {
                        text: "󰤭"
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 24
                        color: Theme.grey
                        Layout.alignment: Qt.AlignHCenter
                    }

                    Text {
                        text: "Wi-Fi is turned off"
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 12
                        color: Theme.grey
                        Layout.alignment: Qt.AlignHCenter
                    }

                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: turnOnText.implicitWidth + 20
                        Layout.preferredHeight: 28
                        radius: 0
                        color: turnOnMouse.containsMouse ? Theme.accent : Theme.accent_dim
                        border.width: 1
                        border.color: Theme.accent

                        Text {
                            id: turnOnText
                            anchors.centerIn: parent
                            text: "Turn on Wi-Fi"
                            font.family: "JetBrainsMono Nerd Font Propo"
                            font.pixelSize: 11
                            font.weight: Font.Medium
                            color: Theme.fg
                        }

                        MouseArea {
                            id: turnOnMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (root.networkService) root.networkService.setWifiEnabled(true);
                            }
                        }
                    }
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

                delegate: Rectangle {
                    id: netCard
                    required property var modelData
                    required property int index

                    readonly property bool isExpanded: root.expandedSsid === modelData.ssid
                    readonly property bool isConnecting: root.networkService && root.networkService.connectingSsid === modelData.ssid
                    readonly property bool needsPassword: !modelData.connected && !modelData.known && modelData.secured

                    width: wifiList.width
                    implicitHeight: netCol.implicitHeight + 16
                    height: implicitHeight
                    radius: 0
                    color: Theme.bg2
                    border.width: 1
                    border.color: modelData.connected
                        ? Theme.accent
                        : (isExpanded || netHeaderMouse.containsMouse ? Theme.fg : Theme.grey)

                    Behavior on border.color {
                        ColorAnimation { duration: 120 }
                    }

                    ColumnLayout {
                        id: netCol
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.margins: 8
                        spacing: 8

                        // Network header row
                        Item {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 26

                            RowLayout {
                                anchors.fill: parent
                                spacing: 8

                                Text {
                                    text: root.signalIcon(netCard.modelData.signal, netCard.modelData.secured)
                                    font.family: "JetBrainsMono Nerd Font Propo"
                                    font.pixelSize: 15
                                    color: netCard.modelData.connected ? Theme.accent : Theme.fg
                                    verticalAlignment: Text.AlignVCenter
                                }

                                Text {
                                    text: netCard.modelData.ssid
                                    font.family: "JetBrainsMono Nerd Font Propo"
                                    font.pixelSize: 12
                                    font.weight: netCard.modelData.connected ? Font.DemiBold : Font.Normal
                                    color: netCard.modelData.connected ? Theme.accent : Theme.fg
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                    verticalAlignment: Text.AlignVCenter
                                }

                                Text {
                                    visible: netCard.isConnecting || netCard.modelData.connected || netCard.modelData.known
                                    text: netCard.isConnecting
                                        ? "Connecting..."
                                        : (netCard.modelData.connected ? "Connected" : "Saved")
                                    font.family: "JetBrainsMono Nerd Font Propo"
                                    font.pixelSize: 10
                                    font.weight: netCard.modelData.connected ? Font.DemiBold : Font.Normal
                                    color: netCard.isConnecting || netCard.modelData.connected ? Theme.accent : Theme.grey
                                    verticalAlignment: Text.AlignVCenter
                                }

                                Text {
                                    text: `${netCard.modelData.signal}%`
                                    font.family: "JetBrainsMono Nerd Font Propo"
                                    font.pixelSize: 10
                                    color: Theme.grey
                                    verticalAlignment: Text.AlignVCenter
                                }
                            }

                            MouseArea {
                                id: netHeaderMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (root.expandedSsid === netCard.modelData.ssid) {
                                        root.resetTransientState();
                                    } else {
                                        root.expandedSsid = netCard.modelData.ssid;
                                        root.passwordText = "";
                                        root.showPassword = false;
                                    }
                                }
                            }
                        }

                        // Expanded Windows-like connection controls
                        ColumnLayout {
                            visible: netCard.isExpanded
                            Layout.fillWidth: true
                            spacing: 8

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 1
                                color: Theme.bg
                            }

                            Text {
                                text: netCard.modelData.secured
                                    ? `Secured (${netCard.modelData.security.toUpperCase()})`
                                    : "Open network"
                                font.family: "JetBrainsMono Nerd Font Propo"
                                font.pixelSize: 10
                                color: Theme.grey
                            }

                            // Password input for unknown secured networks
                            Rectangle {
                                visible: netCard.needsPassword
                                Layout.fillWidth: true
                                Layout.preferredHeight: 30
                                radius: 0
                                color: Theme.bg
                                border.width: 1
                                border.color: passInput.activeFocus ? Theme.accent : Theme.grey

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 6
                                    spacing: 6

                                    TextInput {
                                        id: passInput
                                        Layout.fillWidth: true
                                        Layout.alignment: Qt.AlignVCenter
                                        color: Theme.fg
                                        font.family: "JetBrainsMono Nerd Font Propo"
                                        font.pixelSize: 11
                                        echoMode: root.showPassword ? TextInput.Normal : TextInput.Password
                                        clip: true
                                        selectByMouse: true
                                        selectionColor: Theme.accent_dim
                                        selectedTextColor: Theme.fg
                                        text: root.passwordText

                                        onTextChanged: {
                                            if (netCard.isExpanded) {
                                                root.passwordText = text;
                                            }
                                        }

                                        onActiveFocusChanged: {
                                            root.inputFocused = activeFocus;
                                        }

                                        Text {
                                            anchors.fill: parent
                                            verticalAlignment: Text.AlignVCenter
                                            text: "Enter security key..."
                                            color: Theme.grey
                                            font.family: "JetBrainsMono Nerd Font Propo"
                                            font.pixelSize: 11
                                            elide: Text.ElideRight
                                            visible: !passInput.text && !passInput.inputMethodComposing
                                        }

                                        Keys.onEscapePressed: (event) => {
                                            passInput.focus = false;
                                            event.accepted = true;
                                        }

                                        Keys.onReturnPressed: (event) => {
                                            if (root.networkService && passInput.text.length > 0) {
                                                root.networkService.connectWifi(
                                                    netCard.modelData.ssid,
                                                    passInput.text,
                                                    netCard.modelData.security
                                                );
                                            }
                                            event.accepted = true;
                                        }

                                        Keys.onEnterPressed: (event) => {
                                            if (root.networkService && passInput.text.length > 0) {
                                                root.networkService.connectWifi(
                                                    netCard.modelData.ssid,
                                                    passInput.text,
                                                    netCard.modelData.security
                                                );
                                            }
                                            event.accepted = true;
                                        }
                                    }

                                    Text {
                                        text: root.showPassword ? "󰈉" : "󰈈"
                                        font.family: "JetBrainsMono Nerd Font Propo"
                                        font.pixelSize: 13
                                        color: eyeMouse.containsMouse ? Theme.fg : Theme.grey

                                        MouseArea {
                                            id: eyeMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.showPassword = !root.showPassword
                                        }
                                    }
                                }
                            }

                            // Action buttons row
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Item { Layout.fillWidth: true }

                                // Forget button (if saved)
                                Rectangle {
                                    visible: netCard.modelData.known
                                    Layout.preferredWidth: forgetText.implicitWidth + 16
                                    Layout.preferredHeight: 26
                                    radius: 0
                                    color: forgetMouse.containsMouse ? Theme.bg : "transparent"
                                    border.width: 1
                                    border.color: forgetMouse.containsMouse ? Theme.red : Theme.grey

                                    Text {
                                        id: forgetText
                                        anchors.centerIn: parent
                                        text: "Forget"
                                        font.family: "JetBrainsMono Nerd Font Propo"
                                        font.pixelSize: 11
                                        color: forgetMouse.containsMouse ? Theme.red : Theme.grey
                                    }

                                    MouseArea {
                                        id: forgetMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (root.networkService) {
                                                root.networkService.forgetWifi(netCard.modelData.ssid);
                                                root.resetTransientState();
                                            }
                                        }
                                    }
                                }

                                // Disconnect / Connect primary button
                                Rectangle {
                                    readonly property bool canConnect: !netCard.needsPassword || root.passwordText.length > 0
                                    enabled: !netCard.isConnecting && (netCard.modelData.connected || canConnect)
                                    opacity: enabled ? 1.0 : 0.45
                                    Layout.preferredWidth: primaryBtnText.implicitWidth + 18
                                    Layout.preferredHeight: 26
                                    radius: 0
                                    color: netCard.modelData.connected
                                        ? (primaryBtnMouse.containsMouse ? Theme.bg : "transparent")
                                        : (primaryBtnMouse.containsMouse ? Theme.accent : Theme.accent_dim)
                                    border.width: 1
                                    border.color: netCard.modelData.connected
                                        ? (primaryBtnMouse.containsMouse ? Theme.fg : Theme.grey)
                                        : Theme.accent

                                    Text {
                                        id: primaryBtnText
                                        anchors.centerIn: parent
                                        text: netCard.isConnecting
                                            ? "Connecting..."
                                            : (netCard.modelData.connected ? "Disconnect" : "Connect")
                                        font.family: "JetBrainsMono Nerd Font Propo"
                                        font.pixelSize: 11
                                        font.weight: Font.Medium
                                        color: Theme.fg
                                    }

                                    MouseArea {
                                        id: primaryBtnMouse
                                        anchors.fill: parent
                                        enabled: parent.enabled
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (!root.networkService) return;
                                            if (netCard.modelData.connected) {
                                                root.networkService.disconnectWifi();
                                            } else {
                                                root.networkService.connectWifi(
                                                    netCard.modelData.ssid,
                                                    netCard.needsPassword ? root.passwordText : "",
                                                    netCard.modelData.security
                                                );
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // Empty state when Wi-Fi is on but no networks found
                Item {
                    anchors.centerIn: parent
                    width: parent.width
                    height: 90
                    visible: root.networkService && root.networkService.wifiEnabled && root.networkService.wifiNetworks.length === 0

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 6

                        Text {
                            text: root.networkService && root.networkService.scanning ? "󰑓" : "󰤯"
                            font.family: "JetBrainsMono Nerd Font Propo"
                            font.pixelSize: 22
                            color: Theme.grey
                            Layout.alignment: Qt.AlignHCenter
                        }

                        Text {
                            text: root.networkService && root.networkService.scanning
                                ? "Scanning for networks..."
                                : "No Wi-Fi networks found"
                            font.family: "JetBrainsMono Nerd Font Propo"
                            font.pixelSize: 11
                            color: Theme.grey
                            Layout.alignment: Qt.AlignHCenter
                        }
                    }
                }
            }
        }
    }
}
