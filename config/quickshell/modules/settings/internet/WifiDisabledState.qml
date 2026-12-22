import QtQuick
import QtQuick.Layouts
import "../../../themes"

Rectangle {
    id: root

    signal enableRequested()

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
                onClicked: root.enableRequested()
            }
        }
    }
}
