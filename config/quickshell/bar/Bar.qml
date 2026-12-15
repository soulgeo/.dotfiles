import QtQuick
import Quickshell
import Quickshell.Io
import "../themes"

PanelWindow {
    id: root

    property bool launcherOpen: false
    property bool homeOpen: false
    property bool settingsOpen: false
    property bool powerMenuOpen: false
    required property var networkService
    required property var brightnessService
    required property var mprisService
    property bool dndEnabled: false

    signal settingsClicked()
    signal powerClicked()
    signal launcherClicked()
    signal homeClicked()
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

        Rectangle {
            id: logoDivider
            anchors.left: logoContainer.right
            anchors.verticalCenter: parent.verticalCenter
            width: 1
            height: 28
            color: Theme.mode === "dark" ? Qt.lighter(Theme.bg, 1.8) : Qt.darker(Theme.bg, 1.8)
        }

        Workspaces {
            anchors.left: logoDivider.right
            anchors.leftMargin: 2
            anchors.verticalCenter: parent.verticalCenter
        }

        Home {
            anchors.centerIn: parent
            active: root.homeOpen
            isPlaying: root.mprisService ? root.mprisService.isPlaying : false
            onClicked: root.homeClicked()
        }

        Row {
            id: rightItems
            anchors.right: powerDivider.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            height: parent.height
            spacing: 0

            Tray {
                anchors.verticalCenter: parent.verticalCenter
            }

            StatusButton {
                anchors.verticalCenter: parent.verticalCenter
                networkService: root.networkService
                brightnessService: root.brightnessService
                dndEnabled: root.dndEnabled
                active: root.settingsOpen
                onClicked: root.settingsClicked()
            }

            BatteryButton {
                id: batteryButton
                anchors.verticalCenter: parent.verticalCenter
                iconSlotWidth: 32
            }
        }

        Rectangle {
            id: powerDivider
            anchors.right: powerButton.left
            anchors.verticalCenter: parent.verticalCenter
            width: 1
            height: 28
            color: Theme.mode === "dark" ? Qt.lighter(Theme.bg, 1.8) : Qt.darker(Theme.bg, 1.8)
        }

        BarButton {
            id: powerButton
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            buttonWidth: 46
            icon: "󰐥"
            iconColor: Theme.red
            indicatorOffsetX: -1
            active: root.powerMenuOpen
            onClicked: root.powerClicked()
        }
    }
}
