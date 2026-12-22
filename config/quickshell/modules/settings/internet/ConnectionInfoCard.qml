import QtQuick
import QtQuick.Layouts
import "../../../themes"
import "../../../utils/format.js" as Format

Rectangle {
    id: infoCard

    required property var networkService

    readonly property var detailRows: {
        const conn = infoCard.networkService ? infoCard.networkService.activeConnection : null;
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

    implicitHeight: infoColumn.implicitHeight + 20
    radius: 0
    color: Theme.bg2
    border.width: 1
    border.color: (infoCard.networkService && infoCard.networkService.isOnline) ? Theme.accent_dim : Theme.grey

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
                border.color: (infoCard.networkService && infoCard.networkService.isOnline) ? Theme.accent : Theme.grey

                Text {
                    anchors.centerIn: parent
                    readonly property var conn: infoCard.networkService ? infoCard.networkService.activeConnection : null
                    text: {
                        if (!conn || conn.type === "none") return "󰤭";
                        if (conn.type === "ethernet") return "󰈀";
                        return Format.wifiSignalIcon(conn.signal || 0, false);
                    }
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 17
                    color: (infoCard.networkService && infoCard.networkService.isOnline) ? Theme.accent : Theme.grey
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Text {
                        text: infoCard.networkService ? infoCard.networkService.activeConnection.name : "Not Connected"
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        color: Theme.fg
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    Rectangle {
                        id: ifaceBadge
                        readonly property string iface: infoCard.networkService ? (infoCard.networkService.activeConnection.interfaceName || "") : ""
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
                    readonly property var conn: infoCard.networkService ? infoCard.networkService.activeConnection : null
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
                model: infoCard.detailRows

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
