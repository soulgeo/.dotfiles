import QtQuick
import Quickshell
import "../themes"

Item {
    id: root

    property bool active: false
    property bool isPlaying: false

    signal clicked()

    implicitWidth: clockText.implicitWidth + 16
    implicitHeight: parent ? parent.height : 36
    width: implicitWidth
    height: implicitHeight

    Behavior on implicitWidth {
        NumberAnimation {
            duration: 180
            easing.type: Easing.OutCubic
        }
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Text {
        id: clockText
        anchors.centerIn: parent
        font.family: "JetBrainsMono Nerd Font Propo"
        font.pixelSize: 13
        color: hoverHandler.hovered ? Qt.lighter(Theme.fg, 1.25) : Theme.fg
        text: Qt.formatDateTime(clock.date, "HH:mm")

        Behavior on color {
            ColorAnimation { duration: 120 }
        }
    }

    /*
    Row {
        id: contentRow
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: clockText.right
        spacing: 0

        // Gap before visualizer only when playing
        Item {
            height: 1
            width: Math.round(10 * cavaVisualizer.expandProgress)
        }

        CavaVisualizer {
            id: cavaVisualizer
            anchors.verticalCenter: parent.verticalCenter
            active: root.isPlaying
            barColor: hoverHandler.hovered ? Qt.lighter(Theme.accent, 1.2) : Theme.accent
        }
    }
    */

    Rectangle {
        id: activeIndicator
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 2
        opacity: root.active ? 1.0 : 0.0
        width: root.active ? Math.min(28, clockText.implicitWidth) : 0
        height: 2
        radius: height / 2
        color: hoverHandler.hovered ? Qt.lighter(Theme.accent, 1.25) : Theme.accent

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
            ColorAnimation { duration: 120 }
        }
    }

    Item {
        id: hitArea
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: clockText.left
        anchors.leftMargin: -8
        anchors.right: clockText.right
        anchors.rightMargin: -8

        HoverHandler {
            id: hoverHandler
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.clicked()
        }
    }
}
