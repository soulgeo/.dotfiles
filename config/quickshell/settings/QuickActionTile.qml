import QtQuick
import QtQuick.Layouts
import "../themes"

Rectangle {
    id: root

    required property string title
    required property string icon
    property bool active: false
    property string subtitle: ""
    property string badgeText: ""
    property color activeIconColor: Theme.fg
    property color activeColor: Qt.lighter(Theme.bg, 1.3)

    signal toggleClicked()
    signal menuClicked()

    Layout.fillWidth: true
    Layout.preferredWidth: 0
    Layout.preferredHeight: 46
    color: Theme.bg

    // Smoothly fades the active tint without RGB ColorAnimation brightening
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: root.activeColor
        opacity: root.active ? 1.0 : 0.0

        Behavior on opacity {
            NumberAnimation {
                duration: 140
                easing.type: Easing.OutCubic
            }
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 4
        anchors.rightMargin: 4
        spacing: 0

        Item {
            id: toggleArea
            Layout.fillWidth: true
            Layout.fillHeight: true

            Text {
                id: iconText
                anchors.centerIn: parent
                text: root.icon
                font.family: "JetBrainsMono Nerd Font Propo"
                font.pixelSize: 20
                color: root.active
                    ? root.activeIconColor
                    : (toggleMouse.containsMouse ? Qt.lighter(Theme.grey, 1.1) : Theme.grey)
            }

            Rectangle {
                visible: root.badgeText !== ""
                width: 6
                height: 6
                radius: 3
                anchors.top: iconText.top
                anchors.right: iconText.right
                anchors.topMargin: -1
                anchors.rightMargin: -3
                color: root.activeColor
            }

            Rectangle {
                id: activeIndicator
                anchors.horizontalCenter: iconText.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 5
                opacity: root.active ? 1.0 : 0.0
                width: root.active ? 10 : 0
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
                id: toggleMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.toggleClicked()
            }
        }

        Item {
            id: arrowArea
            Layout.preferredWidth: 26
            Layout.fillHeight: true

            Text {
                anchors.centerIn: parent
                text: "󰅂"
                font.family: "JetBrainsMono Nerd Font Propo"
                font.pixelSize: 15
                color: root.active
                    ? Theme.fg
                    : (arrowMouse.containsMouse ? Qt.lighter(Theme.grey, 1.1) : Theme.grey)
            }

            MouseArea {
                id: arrowMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.menuClicked()
            }
        }
    }
}
