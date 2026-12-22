import QtQuick
import QtQuick.Layouts
import "../themes"

Item {
    id: root

    required property string icon
    required property string message
    property int iconSize: 28
    property int textSize: 13
    property color iconColor: Theme.grey
    property color textColor: Theme.grey
    property int spacing: 8
    property int stateHeight: 120

    anchors.centerIn: parent
    width: parent ? parent.width : 0
    height: stateHeight

    ColumnLayout {
        anchors.centerIn: parent
        spacing: root.spacing

        Text {
            text: root.icon
            font.family: "JetBrainsMono Nerd Font Propo"
            font.pixelSize: root.iconSize
            color: root.iconColor
            Layout.alignment: Qt.AlignHCenter
        }

        Text {
            text: root.message
            font.family: "JetBrainsMono Nerd Font Propo"
            font.pixelSize: root.textSize
            color: root.textColor
            Layout.alignment: Qt.AlignHCenter
        }
    }
}
