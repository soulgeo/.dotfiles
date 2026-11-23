import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../common"

BaseOverlay {
    id: root

    cardWidth: 210
    cardHeight: 230
    alignment: "top-right"

    property int selectedIndex: 0

    onIsOpenChanged: {
        if (isOpen) {
            selectedIndex = 0
        }
    }

    readonly property var actions: [
        { label: "Shutdown", icon: "󰐥", color: "#f38ba8", action: () => poweroffProc.running = true },
        { label: "Reboot", icon: "󰜉", color: "#a6e3a1", action: () => rebootProc.running = true },
        { label: "Suspend", icon: "󰤄", color: "#f9e2af", action: () => suspendProc.running = true },
        { label: "Lock", icon: "", color: "#89b4fa", action: () => lockProc.running = true },
        { label: "Logout", icon: "󰗽", color: "#fab387", action: () => logoutProc.running = true }
    ]

    onKeyPressed: (event) => {
        if (event.key === Qt.Key_J || event.key === Qt.Key_Down) {
            root.selectedIndex = (root.selectedIndex + 1) % actions.length
            event.accepted = true
        } else if (event.key === Qt.Key_K || event.key === Qt.Key_Up) {
            root.selectedIndex = (root.selectedIndex - 1 + actions.length) % actions.length
            event.accepted = true
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            if (root.selectedIndex >= 0 && root.selectedIndex < actions.length) {
                root.closeRequested()
                actions[root.selectedIndex].action()
            }
            event.accepted = true
        }
    }

    Process { id: poweroffProc; command: ["systemctl", "poweroff"] }
    Process { id: rebootProc; command: ["systemctl", "reboot"] }
    Process { id: suspendProc; command: ["systemctl", "suspend"] }
    Process { id: lockProc; command: ["loginctl", "lock-session"] }
    Process { id: logoutProc; command: ["hyprctl", "dispatch", "exit"] }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 6

        Repeater {
            model: root.actions

            Rectangle {
                id: btn
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 0

                readonly property bool isSelected: root.selectedIndex === index

                color: isSelected ? "#2a2a34" : (btnMouse.containsMouse ? "#1e1e24" : "transparent")
                border.color: isSelected ? "#3b3b4a" : "transparent"
                border.width: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 10

                    Rectangle {
                        Layout.preferredWidth: 3
                        Layout.preferredHeight: 14
                        radius: 1.5
                        color: modelData.color
                        opacity: btn.isSelected ? 1.0 : 0.0
                    }

                    Item {
                        Layout.preferredWidth: 22
                        Layout.preferredHeight: 22
                        Layout.alignment: Qt.AlignVCenter

                        Text {
                            anchors.centerIn: parent
                            text: modelData.icon
                            font.family: "JetBrainsMono Nerd Font Propo"
                            font.pixelSize: 16
                            color: modelData.color
                        }
                    }

                    Text {
                        text: modelData.label
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 13
                        font.weight: btn.isSelected ? Font.DemiBold : Font.Normal
                        color: btn.isSelected ? "#FFFFFF" : "#EEEEEE"
                        Layout.fillWidth: true
                        verticalAlignment: Text.AlignVCenter
                    }
                }

                MouseArea {
                    id: btnMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: root.selectedIndex = index
                    onClicked: {
                        root.closeRequested()
                        modelData.action()
                    }
                }
            }
        }
    }
}
