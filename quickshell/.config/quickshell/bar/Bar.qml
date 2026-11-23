import QtQuick
import Quickshell
import Quickshell.Io

PanelWindow {
    id: root

    signal settingsClicked()
    signal powerClicked()
    signal launcherClicked()
    signal emptyClicked()

    anchors.top: true
    anchors.left: true
    anchors.right: true

    implicitHeight: 36
    color: "transparent"

    Rectangle {
        id: barRect
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width
        height: parent.height
        color: "#121212"

        MouseArea {
            anchors.fill: parent
            onClicked: root.emptyClicked()
        }

        Rectangle {
            id: logoContainer
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            width: 36
            height: 24
            color: "transparent"
            radius: 12

            Text {
                id: logo
                anchors.centerIn: parent
                text: ""
                font.family: "JetBrainsMono Nerd Font Propo"
                font.pixelSize: 18
                color: "#DF6464"
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.launcherClicked()
            }
        }

        Workspaces {
            anchors.left: logoContainer.right
            anchors.leftMargin: 4
            anchors.verticalCenter: parent.verticalCenter
        }

        Clock {
            anchors.centerIn: parent
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 14

            Tray {
                anchors.verticalCenter: parent.verticalCenter
            }

            Rectangle {
                id: settingsContainer
                anchors.verticalCenter: parent.verticalCenter
                width: 20
                height: 26
                color: "transparent"

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    color: "#EEEEEE"
                    text: ""
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 18
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.settingsClicked()
                }
            }

            Rectangle {
                id: powerContainer
                anchors.verticalCenter: parent.verticalCenter
                width: 20
                height: 26
                color: "transparent"

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    color: "#DF6464"
                    text: "󰐥"
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 18
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.powerClicked()
                }
            }
        }
    }
}
