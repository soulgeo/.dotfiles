import QtQuick
import Quickshell.Services.UPower
import "../themes"

Item {
    id: batteryRoot

    property bool showPercent: false
    property int iconSlotWidth: 22
    property int iconSize: 16
    property real expandProgress: 0.0

    Behavior on expandProgress {
        NumberAnimation {
            duration: 180
            easing.type: Easing.OutCubic
        }
    }

    onShowPercentChanged: expandProgress = showPercent ? 1.0 : 0.0

    readonly property var laptopBattery: {
        const list = UPower.devices ? UPower.devices.values : [];
        for (let i = 0; i < list.length; i++) {
            const dev = list[i];
            if (dev && dev.isLaptopBattery && dev.isPresent) {
                return dev;
            }
        }
        return null;
    }

    readonly property bool hasLaptopBattery: laptopBattery !== null
    readonly property int batteryPercent: hasLaptopBattery
        ? Math.round(laptopBattery.percentage * 100)
        : 0
    readonly property bool isCharging: hasLaptopBattery
        && laptopBattery.state === UPowerDeviceState.Charging

    readonly property color statusColor: {
        if (isCharging) return Theme.green;
        if (batteryPercent < 10) return Theme.warning;
        return Theme.fg;
    }

    readonly property int labelSpan: Math.ceil(percentLabel.implicitWidth) + 6

    function batteryIconFor(pct, charging) {
        if (charging) return "";
        if (pct >= 90) return "";
        if (pct >= 75) return "";
        if (pct >= 50) return "";
        if (pct >= 25) return "";
        if (pct >= 10) return "";
        return "󰂃";
    }

    visible: hasLaptopBattery
    implicitHeight: parent ? parent.height : 36
    height: implicitHeight
    implicitWidth: iconSlotWidth + Math.round(labelSpan * expandProgress)
    width: implicitWidth

    Item {
        id: iconSlot
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: batteryRoot.iconSlotWidth

        Text {
            anchors.centerIn: parent
            text: batteryRoot.batteryIconFor(batteryRoot.batteryPercent, batteryRoot.isCharging)
            font.family: "JetBrainsMono Nerd Font Propo"
            font.pixelSize: batteryRoot.iconSize
            color: batteryHover.hovered
                ? Qt.lighter(batteryRoot.statusColor, 1.25)
                : batteryRoot.statusColor

            Behavior on color {
                ColorAnimation {
                    duration: 120
                }
            }
        }
    }

    Item {
        id: percentClip
        anchors.left: iconSlot.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        clip: true
        width: Math.max(0, batteryRoot.width - batteryRoot.iconSlotWidth)

        Text {
            id: percentLabel
            anchors.verticalCenter: parent.verticalCenter
            x: Math.round((batteryRoot.expandProgress - 1.0) * implicitWidth) + 4
            opacity: batteryRoot.expandProgress
            text: batteryRoot.batteryPercent + "%"
            font.family: "JetBrainsMono Nerd Font Propo"
            font.pixelSize: 12
            font.weight: Font.Medium
            color: batteryHover.hovered
                ? Qt.lighter(batteryRoot.statusColor, 1.25)
                : batteryRoot.statusColor

            Behavior on color {
                ColorAnimation {
                    duration: 120
                }
            }
        }
    }

    HoverHandler {
        id: batteryHover
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: batteryRoot.showPercent = !batteryRoot.showPercent
    }
}
