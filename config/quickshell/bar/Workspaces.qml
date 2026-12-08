import QtQuick
import Quickshell.Hyprland
import "../components"
import "../themes"

Item {
    id: root

    implicitWidth: wsRow.width
    implicitHeight: wsRow.height
    width: implicitWidth
    height: implicitHeight

    readonly property int wsWidth: 34
    readonly property int wsSpacing: 2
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
            activeIndicator.snapTo(targetX);
            return;
        }

        activeIndicator.moveTo(targetX);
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

            readonly property var wsIcons: ["", "", "", "", ""]
            readonly property var wsIconHorizontalOffset: [0, 0, 0, 0, -0.5]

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
                    anchors.horizontalCenterOffset: wsRepeater.wsIconHorizontalOffset[parent.index]
                    text: wsRepeater.wsIcons[parent.index] ?? (parent.index + 1)
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 12
                    color: parent.ws 
                        ? (wsMouse.hovered ? Qt.lighter(Theme.fg, 1.3) : Theme.fg) 
                        : (wsMouse.hovered ? Qt.lighter(Theme.grey, 1.3) : Theme.grey) 

                    Behavior on color {
                        ColorAnimation {
                            duration: 120
                        }
                    }
                }

                HoverHandler {
                    id: wsMouse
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

    StretchIndicator {
        id: activeIndicator
        orientation: "horizontal"
        thickness: root.dotHeight
        compactLength: root.dotWidth
        stretchedLength: root.stretchedWidth
        halfDuration: root.halfDuration
        indicatorColor: Theme.fg
        y: wsRow.height - height - 4
    }
}
