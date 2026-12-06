import QtQuick
import Quickshell
import Quickshell.Io
import "../themes"

PanelWindow {
    id: root

    property bool launcherOpen: false
    property bool notificationsOpen: false
    property bool settingsOpen: false
    property bool powerMenuOpen: false
    property int notificationCount: 0
    property bool dndEnabled: false

    signal settingsClicked()
    signal notificationsClicked()
    signal dndToggleClicked()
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

            BarButton {
                anchors.verticalCenter: parent.verticalCenter
                icon: root.dndEnabled ? "󰪑" : "󰂜"
                iconSize: 16
                iconColor: root.dndEnabled ? Theme.grey : Theme.fg
                indicatorColor: Theme.fg
                active: root.notificationsOpen
                showBadge: root.notificationCount > 0 && !root.dndEnabled
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: root.notificationsClicked()
                onRightClicked: root.dndToggleClicked()
            }

            BarButton {
                anchors.verticalCenter: parent.verticalCenter
                icon: ""
                active: root.settingsOpen
                onClicked: root.settingsClicked()
            }

            BarButton {
                anchors.verticalCenter: parent.verticalCenter
                buttonWidth: 46
                icon: "󰐥"
                iconColor: Theme.accent
                indicatorOffsetX: -1
                active: root.powerMenuOpen
                onClicked: root.powerClicked()
            }
        }
    }
}
