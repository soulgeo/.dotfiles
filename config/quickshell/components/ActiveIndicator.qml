import QtQuick
import "../themes"

Rectangle {
    id: root

    property bool active: false
    property real indicatorWidth: 8
    property real indicatorHeight: 3
    property color indicatorColor: Theme.accent
    property bool animateColor: true
    property int duration: 150
    property int colorDuration: 120

    opacity: active ? 1.0 : 0.0
    width: active ? indicatorWidth : 0
    height: indicatorHeight
    radius: height / 2
    color: indicatorColor

    Behavior on width {
        NumberAnimation {
            duration: root.duration
            easing.type: Easing.OutCubic
        }
    }

    Behavior on opacity {
        NumberAnimation {
            duration: root.duration
            easing.type: Easing.OutCubic
        }
    }

    Behavior on color {
        enabled: root.animateColor
        ColorAnimation {
            duration: root.colorDuration
        }
    }
}
