import QtQuick
import Quickshell
import Quickshell.Io
import "../themes"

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
            anchors.leftMargin: 0
            anchors.verticalCenter: parent.verticalCenter
            width: 46
            height: parent.height
            color: "transparent"
            radius: 12


            Text {
                id: logo
                anchors.centerIn: parent
                anchors.horizontalCenterOffset: 2
                text: ""
                font.family: "JetBrainsMono Nerd Font Propo"
                font.pixelSize: 18
                color: menuMouse.hovered ? Qt.lighter(Theme.blue, 1.25) : Theme.blue

                Behavior on color {
                    ColorAnimation {
                        duration: 120
                    }
                }
            }

            Rectangle {
                id: launcherOpenIndicator
                anchors.horizontalCenter: logo.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 2
                opacity: root.launcherOpen ? 1.0 : 0.0
                y: logoContainer.height + 1
                width: root.launcherOpen ? 8 : 0
                height: 3
                radius: height / 2
                color: menuMouse.hovered ? Qt.lighter(Theme.blue, 1.25) : Theme.blue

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

                Behavior on color {
                    ColorAnimation {
                        duration: 120
                    }
                }
            }

            HoverHandler {
                id: menuMouse
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.launcherClicked()
            }
        }

        Workspaces {
            anchors.left: logoContainer.right
            anchors.leftMargin: 2
            anchors.verticalCenter: parent.verticalCenter
        }

        Clock {
            anchors.centerIn: parent
        }

        Tray {
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: rightItems.left
            anchors.rightMargin: 12
        }

        Row {
            id: rightItems
            anchors.right: parent.right
            anchors.rightMargin: 0
            anchors.verticalCenter: parent.verticalCenter
            height: parent.height
            spacing: 2

            Rectangle {
                id: settingsContainer
                anchors.verticalCenter: parent.verticalCenter
                width: 34
                height: parent.height
                color: "transparent"

                Text {
                    anchors.centerIn: parent
                    color: settingsMouse.hovered ? Qt.lighter(Theme.fg, 1.25) : Theme.fg
                    text: ""
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 18

                    Behavior on color {
                        ColorAnimation {
                            duration: 120
                        }
                    }
                }

                Rectangle {
                    id: settingsOpenIndicator
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 2
                    opacity: root.settingsOpen ? 1.0 : 0.0
                    y: settingsContainer.height + 1
                    width: root.settingsOpen ? 8 : 0
                    height: 3
                    radius: height / 2
                    color: settingsMouse.hovered ? Qt.lighter(Theme.fg, 1.25) : Theme.fg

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

                    Behavior on color {
                        ColorAnimation {
                            duration: 120
                        }
                    }
                }

                HoverHandler {
                    id: settingsMouse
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
                width: 46
                height: parent.height
                color: "transparent"

                Text {
                    id: powerIcon
                    anchors.centerIn: parent
                    color: powerMouse.hovered ? Qt.lighter(Theme.accent, 1.25) : Theme.accent
                    text: "󰐥"
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 18

                    Behavior on color {
                        ColorAnimation {
                            duration: 120
                        }
                    }
                }

                Rectangle {
                    id: powerMenuOpenIndicator
                    anchors.horizontalCenter: powerIcon.horizontalCenter
                    anchors.horizontalCenterOffset: -1
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 2
                    opacity: root.powerMenuOpen ? 1.0 : 0.0
                    y: powerContainer.height + 1
                    width: root.powerMenuOpen ? 8 : 0
                    height: 3
                    radius: height / 2
                    color: powerMouse.hovered ? Qt.lighter(Theme.accent, 1.25) : Theme.accent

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

                    Behavior on color {
                        ColorAnimation {
                            duration: 120
                        }
                    }
                }

                HoverHandler {
                    id: powerMouse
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
