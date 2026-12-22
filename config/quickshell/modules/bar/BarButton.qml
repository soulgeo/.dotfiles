import QtQuick
import "../../components"
import "../../themes"

Item {
    id: root

    required property string icon
    property bool active: false
    property color iconColor: Theme.fg
    property color indicatorColor: iconColor
    property int buttonWidth: 34
    property int iconSize: 18
    property real iconOffsetX: 0
    property real indicatorOffsetX: 0
    property bool showBadge: false
    property color badgeColor: Theme.accent
    property int acceptedButtons: Qt.LeftButton

    signal clicked()
    signal rightClicked()

    implicitWidth: buttonWidth
    implicitHeight: parent ? parent.height : 36
    width: implicitWidth
    height: implicitHeight

    Text {
        id: iconText
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: root.iconOffsetX
        text: root.icon
        font.family: "JetBrainsMono Nerd Font Propo"
        font.pixelSize: root.iconSize
        color: hoverHandler.hovered ? Qt.lighter(root.iconColor, 1.25) : root.iconColor

        Behavior on color {
            ColorAnimation {
                duration: 120
            }
        }
    }

    Rectangle {
        visible: root.showBadge
        width: 5
        height: 5
        radius: 2.5
        anchors.top: iconText.top
        anchors.right: iconText.right
        anchors.topMargin: 1
        anchors.rightMargin: 0
        color: root.badgeColor
    }

    ActiveIndicator {
        id: activeIndicator
        anchors.horizontalCenter: iconText.horizontalCenter
        anchors.horizontalCenterOffset: root.indicatorOffsetX
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 2
        active: root.active
        indicatorWidth: 8
        indicatorHeight: 3
        indicatorColor: hoverHandler.hovered ? Qt.lighter(root.indicatorColor, 1.25) : root.indicatorColor
    }

    HoverHandler {
        id: hoverHandler
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: root.acceptedButtons
        cursorShape: Qt.PointingHandCursor
        onClicked: (mouse) => {
            if (mouse.button === Qt.RightButton) {
                root.rightClicked();
            } else {
                root.clicked();
            }
        }
    }
}
