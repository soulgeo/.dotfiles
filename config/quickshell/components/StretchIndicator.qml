import QtQuick
import "../themes"

Rectangle {
    id: root

    property string orientation: "horizontal"

    property int thickness: 3
    property int compactLength: 8
    property int stretchedLength: 26
    property int halfDuration: 80
    property color indicatorColor: Theme.fg

    readonly property bool isHorizontal: orientation === "horizontal"

    visible: false
    radius: thickness / 2
    color: indicatorColor

    width: isHorizontal ? compactLength : thickness
    height: isHorizontal ? thickness : compactLength

    function snapTo(targetPos) {
        moveAnim.stop();
        if (isHorizontal) {
            root.x = targetPos;
            root.width = compactLength;
            root.height = thickness;
        } else {
            root.y = targetPos;
            root.height = compactLength;
            root.width = thickness;
        }
        root.visible = true;
    }

    function moveTo(targetPos) {
        if (!root.visible) {
            snapTo(targetPos);
            return;
        }

        const currentPos = isHorizontal ? root.x : root.y;
        const currentLen = isHorizontal ? root.width : root.height;

        if (Math.abs(targetPos - currentPos) < 0.5 && currentLen === compactLength) {
            return;
        }

        moveAnim.stop();

        const posProp = isHorizontal ? "x" : "y";
        const lenProp = isHorizontal ? "width" : "height";

        posFirstHalf.property = posProp;
        posSecondHalf.property = posProp;
        lenFirstHalf.property = lenProp;
        lenSecondHalf.property = lenProp;

        const startPos = currentPos;
        const delta = stretchedLength - compactLength;
        const travel = targetPos - startPos;

        lenFirstHalf.from = currentLen;
        lenFirstHalf.to = stretchedLength;
        lenSecondHalf.from = stretchedLength;
        lenSecondHalf.to = compactLength;

        const midPos = (targetPos > startPos)
            ? (startPos + travel * 0.45)
            : (startPos - delta + travel * 0.45);

        posFirstHalf.from = startPos;
        posFirstHalf.to = midPos;
        posSecondHalf.from = midPos;
        posSecondHalf.to = targetPos;

        moveAnim.start();
    }

    ParallelAnimation {
        id: moveAnim

        SequentialAnimation {
            NumberAnimation {
                id: posFirstHalf
                target: root
                property: "x"
                duration: root.halfDuration
                easing.type: Easing.InQuad
            }
            NumberAnimation {
                id: posSecondHalf
                target: root
                property: "x"
                duration: root.halfDuration
                easing.type: Easing.OutQuad
            }
        }

        SequentialAnimation {
            NumberAnimation {
                id: lenFirstHalf
                target: root
                property: "width"
                duration: root.halfDuration
                easing.type: Easing.InQuad
            }
            NumberAnimation {
                id: lenSecondHalf
                target: root
                property: "width"
                duration: root.halfDuration
                easing.type: Easing.OutQuad
            }
        }
    }
}
