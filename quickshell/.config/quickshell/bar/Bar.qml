import QtQuick
import Quickshell
import Quickshell.Io
import "../theme"

PanelWindow {
    id: root

    property bool launcherOpen: false
    property bool settingsOpen: false
    property bool powerMenuOpen: false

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
        color: Theme.bg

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
                color: Theme.accent
            }

            Rectangle {
                id: launcherOpenIndicator
                anchors.horizontalCenter: parent.horizontalCenter
                opacity: root.launcherOpen ? 1.0 : 0.0
                y: logoContainer.height + 1
                width: root.launcherOpen ? 8 : 0
                height: 3
                radius: height / 2
                color: Theme.accent

                Behavior on width {
                    NumberAnimation {
                        duration: 150
                        easing.type: Easing.OutCubic
                    }
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: 150
                        easing.type: Easing.OutCubic
                    }
                }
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
                    anchors.centerIn: parent
                    color: Theme.fg
                    text: ""
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 18
                }

                Rectangle {
                    id: settingsOpenIndicator
                    anchors.horizontalCenter: parent.horizontalCenter
                    opacity: root.settingsOpen ? 1.0 : 0.0
                    y: settingsContainer.height + 1
                    width: root.settingsOpen ? 8 : 0
                    height: 3
                    radius: height / 2
                    color: Theme.fg

                    Behavior on width {
                        NumberAnimation {
                            duration: 150
                            easing.type: Easing.OutCubic
                        }
                    }

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 150
                            easing.type: Easing.OutCubic
                        }
                    }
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
                    id: powerIcon
                    anchors.centerIn: parent
                    color: Theme.accent
                    text: "󰐥"
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 18
                }

                Rectangle {
                    id: powerMenuOpenIndicator
                    anchors.horizontalCenter: powerIcon.horizontalCenter
                    anchors.horizontalCenterOffset: -0.5
                    opacity: root.powerMenuOpen ? 1.0 : 0.0
                    y: powerContainer.height + 1
                    width: root.powerMenuOpen ? 8 : 0
                    height: 3
                    radius: height / 2
                    color: Theme.accent

                    Behavior on width {
                        NumberAnimation {
                            duration: 150
                            easing.type: Easing.OutCubic
                        }
                    }

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 150
                            easing.type: Easing.OutCubic
                        }
                    }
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
