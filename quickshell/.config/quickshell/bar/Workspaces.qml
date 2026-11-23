import QtQuick
import Quickshell.Hyprland

Item {
    id: root

    implicitWidth: wsRow.width
    implicitHeight: wsRow.height
    width: implicitWidth
    height: implicitHeight

    readonly property int wsWidth: 30
    readonly property int wsSpacing: 5
    readonly property int dotWidth: 8
    readonly property int dotHeight: 3
    readonly property int stretchedWidth: 26
    readonly property int halfDuration: 80

    // Index 0..4 for workspaces 1..5, or -1 if outside 1..5
    readonly property int activeIndex: {
        const id = Hyprland.focusedWorkspace?.id ?? -1;
        return (id >= 1 && id <= wsRepeater.count) ? (id - 1) : -1;
    }

    function dotXForIndex(idx) {
        const center = wsRow.x + idx * (wsWidth + wsSpacing) + wsWidth / 2;
        return center - dotWidth / 2;
    }

    onActiveIndexChanged: {
        if (activeIndex < 0) return;

        const targetX = dotXForIndex(activeIndex);

        // Snap immediately on initial load before indicator is visible
        if (!activeIndicator.visible) {
            activeIndicator.x = targetX;
            activeIndicator.width = dotWidth;
            activeIndicator.visible = true;
            return;
        }

        if (Math.abs(targetX - activeIndicator.x) < 0.5 && activeIndicator.width === dotWidth) {
            return;
        }

        moveAnim.stop();

        const startX = activeIndicator.x;
        const delta = stretchedWidth - dotWidth;
        const travel = targetX - startX;

        widthFirstHalf.from = activeIndicator.width;
        widthFirstHalf.to = stretchedWidth;
        widthSecondHalf.from = stretchedWidth;
        widthSecondHalf.to = dotWidth;

        if (targetX > startX) {
            // Moving right: glide partway while expanding width, then finish moving as width contracts
            const midX = startX + travel * 0.45;
            xFirstHalf.from = startX;
            xFirstHalf.to = midX;

            xSecondHalf.from = midX;
            xSecondHalf.to = targetX;
        } else {
            // Moving left: shift left by both the stretch delta and part of the travel during expansion,
            // then settle into targetX while contracting back to dotSize
            const midX = startX - delta + travel * 0.45;
            xFirstHalf.from = startX;
            xFirstHalf.to = midX;

            xSecondHalf.from = midX;
            xSecondHalf.to = targetX;
        }

        moveAnim.start();
    }

    Rectangle {
        id: wsBackground
        width: parent.width
        height: parent.height
        anchors.centerIn: parent
        color: "transparent"
    }

    Row {
        id: wsRow
        spacing: root.wsSpacing
        anchors.horizontalCenter: parent.horizontalCenter

        Repeater {
            id: wsRepeater
            model: 5

            // Replace these strings with your actual Nerd Font glyphs (e.g. from nerdfonts.com)
            readonly property var wsIcons: ["", "", "", "", ""]

            Rectangle {
                required property int index

                property var ws: Hyprland.workspaces.values.find(w => w.id === index + 1) ?? null
                property bool isActive: root.activeIndex === index

                width: root.wsWidth
                height: 40
                color: "transparent"

                Text {
                    id: iconText
                    anchors.centerIn: parent
                    text: wsRepeater.wsIcons[parent.index] ?? (parent.index + 1)
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 12
                    color: parent.ws ? "#EEEEEE" : "#808080"

                    Behavior on color {
                        ColorAnimation {
                            duration: 100
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        Hyprland.dispatch(`hl.dsp.focus({ workspace = ${parent.index + 1} })`);
                    }
                }
            }
        }
    }

    Rectangle {
        id: activeIndicator
        visible: false
        y: wsRow.height - height - 4
        width: root.dotWidth
        height: root.dotHeight
        radius: height / 2
        color: "#EEEEEE"
    }

    ParallelAnimation {
        id: moveAnim

        SequentialAnimation {
            NumberAnimation {
                id: xFirstHalf
                target: activeIndicator
                property: "x"
                duration: root.halfDuration
                easing.type: Easing.InQuad
            }
            NumberAnimation {
                id: xSecondHalf
                target: activeIndicator
                property: "x"
                duration: root.halfDuration
                easing.type: Easing.OutQuad
            }
        }

        SequentialAnimation {
            NumberAnimation {
                id: widthFirstHalf
                target: activeIndicator
                property: "width"
                duration: root.halfDuration
                easing.type: Easing.InQuad
            }
            NumberAnimation {
                id: widthSecondHalf
                target: activeIndicator
                property: "width"
                duration: root.halfDuration
                easing.type: Easing.OutQuad
            }
        }
    }
}
