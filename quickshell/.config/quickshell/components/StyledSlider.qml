import QtQuick
import QtQuick.Controls
import "../theme"

Slider {
    id: control

    // Set true when muted (volume) or at 0% (brightness) to shift active bar to muted grey
    property bool muted: false

    // Customizable colors with theme palette as defaults
    property color activeColor: muted ? Theme.grey : Theme.accent
    property color trackColor: Theme.bg2
    property color handleColor: pressed ? Theme.accent : Theme.fg

    property int trackHeight: 6
    property int trackGap: 10
    property int handleWidth: 5
    property int handleHeight: 20

    from: 0.0
    to: 1.0
    stepSize: 0.01

    background: Rectangle {
        x: control.leftPadding
        y: control.topPadding + control.availableHeight / 2 - height / 2
        implicitWidth: 200
        implicitHeight: control.trackHeight
        width: control.availableWidth
        height: implicitHeight
        radius: height / 2
        color: "transparent"

        Rectangle {
            width: Math.max(0, control.visualPosition * parent.width - control.trackGap)
            height: parent.height
            radius: height / 2
            color: control.activeColor
        }

        Rectangle {
            anchors.right: parent.right
            width: Math.max(0, (1 - control.visualPosition) * parent.width - control.trackGap)
            height: parent.height
            radius: height / 2
            color: control.trackColor
        }
    }

    handle: Rectangle {
        x: control.leftPadding + control.visualPosition * (control.availableWidth - width)
        y: control.topPadding + control.availableHeight / 2 - height / 2
        implicitWidth: control.handleWidth
        implicitHeight: control.handleHeight
        radius: width / 2
        color: control.handleColor
    }
}
