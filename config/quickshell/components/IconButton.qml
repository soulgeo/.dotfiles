import QtQuick
import QtQuick.Layouts
import "../themes"

Rectangle {
    id: root

    required property string icon
    property int buttonSize: 28
    property int iconSize: 14
    property bool bordered: false
    property bool active: false
    property bool spinning: false
    property bool spinActive: true
    property color iconColor: {
        if (root.spinning) return Theme.accent;
        if (root.active) return Theme.fg;
        return mouseArea.containsMouse ? Theme.fg : Theme.grey;
    }

    signal clicked()

    Layout.preferredWidth: buttonSize
    Layout.preferredHeight: buttonSize
    implicitWidth: buttonSize
    implicitHeight: buttonSize
    radius: 0

    color: {
        if (!root.bordered) return "transparent";
        if (root.active) return Theme.accent_dim;
        return mouseArea.containsMouse ? Theme.bg2 : "transparent";
    }
    border.width: root.bordered ? 1 : 0
    border.color: {
        if (!root.bordered) return "transparent";
        if (root.active) return Theme.accent;
        return mouseArea.containsMouse ? Theme.fg : Theme.bg2;
    }

    Behavior on color {
        enabled: root.bordered
        ColorAnimation { duration: 120 }
    }

    Behavior on border.color {
        enabled: root.bordered
        ColorAnimation { duration: 120 }
    }

    Text {
        anchors.centerIn: parent
        text: root.icon
        font.family: "JetBrainsMono Nerd Font Propo"
        font.pixelSize: root.iconSize
        color: root.iconColor

        Behavior on color {
            ColorAnimation { duration: 120 }
        }

        RotationAnimation on rotation {
            running: root.spinActive && root.spinning
            from: 0
            to: 360
            duration: 900
            loops: Animation.Infinite
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
