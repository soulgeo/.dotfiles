import QtQuick
import QtQuick.Layouts
import "../../../themes"
import "../../../utils/format.js" as Format

Rectangle {
    id: netCard

    required property var modelData
    required property bool isExpanded
    required property bool isConnecting
    required property bool showPassword
    required property string passwordText

    signal toggleExpanded()
    signal toggleShowPassword()
    signal passwordEdited(string text)
    signal inputFocusChanged(bool focused)
    signal connectRequested(string ssid, string passphrase, string security)
    signal disconnectRequested()
    signal forgetRequested(string ssid)

    readonly property bool needsPassword: !modelData.connected && !modelData.known && modelData.secured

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
                    text: Format.wifiSignalIcon(netCard.modelData.signal, netCard.modelData.secured)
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
                onClicked: netCard.toggleExpanded()
            }
        }

        // Expanded connection controls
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
                        echoMode: netCard.showPassword ? TextInput.Normal : TextInput.Password
                        clip: true
                        selectByMouse: true
                        selectionColor: Theme.accent_dim
                        selectedTextColor: Theme.fg
                        text: netCard.passwordText

                        onTextChanged: {
                            if (netCard.isExpanded) {
                                netCard.passwordEdited(text);
                            }
                        }

                        onActiveFocusChanged: {
                            netCard.inputFocusChanged(activeFocus);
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
                            if (passInput.text.length > 0) {
                                netCard.connectRequested(
                                    netCard.modelData.ssid,
                                    passInput.text,
                                    netCard.modelData.security
                                );
                            }
                            event.accepted = true;
                        }

                        Keys.onEnterPressed: (event) => {
                            if (passInput.text.length > 0) {
                                netCard.connectRequested(
                                    netCard.modelData.ssid,
                                    passInput.text,
                                    netCard.modelData.security
                                );
                            }
                            event.accepted = true;
                        }
                    }

                    Text {
                        text: netCard.showPassword ? "󰈉" : "󰈈"
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 13
                        color: eyeMouse.containsMouse ? Theme.fg : Theme.grey

                        MouseArea {
                            id: eyeMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: netCard.toggleShowPassword()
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
                        onClicked: netCard.forgetRequested(netCard.modelData.ssid)
                    }
                }

                // Disconnect / Connect primary button
                Rectangle {
                    readonly property bool canConnect: !netCard.needsPassword || netCard.passwordText.length > 0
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
                            if (netCard.modelData.connected) {
                                netCard.disconnectRequested();
                            } else {
                                netCard.connectRequested(
                                    netCard.modelData.ssid,
                                    netCard.needsPassword ? netCard.passwordText : "",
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
