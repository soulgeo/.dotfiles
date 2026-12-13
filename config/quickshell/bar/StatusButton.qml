import QtQuick
import Quickshell.Services.Pipewire
import "../themes"

Item {
    id: root

    required property var networkService
    required property var brightnessService
    property bool dndEnabled: false
    property bool active: false
    property int iconSize: 15
    property int iconSlotWidth: 18
    property int iconSpacing: 10
    property int horizontalPadding: 15

    signal clicked()

    implicitWidth: iconRow.implicitWidth + horizontalPadding * 2
    implicitHeight: parent ? parent.height : 36
    width: implicitWidth
    height: implicitHeight

    Behavior on implicitWidth {
        NumberAnimation {
            duration: 150
            easing.type: Easing.OutCubic
        }
    }

    PwObjectTracker {
        objects: [ Pipewire.defaultAudioSink ]
    }

    readonly property var audioSink: Pipewire.defaultAudioSink
    readonly property bool volumeMuted: (audioSink && audioSink.audio) ? audioSink.audio.muted : false
    readonly property real volumeLevel: (audioSink && audioSink.audio) ? audioSink.audio.volume : 0
    readonly property int volumePercent: Math.round(volumeLevel * 100)

    readonly property string volumeIconText: {
        if (volumeMuted || volumePercent <= 0) return "󰝟";
        if (volumePercent < 34) return "󰕿";
        if (volumePercent < 67) return "󰖀";
        return "󰕾";
    }
    readonly property color volumeIconColor: volumeMuted
        ? Theme.warning
        : (volumePercent <= 0 ? Theme.grey : Theme.fg)

    readonly property int brightnessLevel: brightnessService ? brightnessService.brightness : 50
    readonly property string brightnessIconText: {
        if (brightnessLevel <= 33) return "󰃞";
        if (brightnessLevel <= 66) return "󰃝";
        return "󰃟";
    }
    readonly property color brightnessIconColor: brightnessLevel <= 0 ? Theme.grey : Theme.fg

    readonly property bool netEnabled: networkService ? networkService.internetEnabled : false
    readonly property bool netWifiAvailable: networkService ? networkService.wifiAvailable : false
    readonly property string netConnType: networkService ? networkService.connectionType : "none"
    readonly property int netSignal: networkService && networkService.activeConnection
        ? (networkService.activeConnection.signal || 0)
        : 0

    readonly property string internetIconText: {
        if (!netEnabled) {
            return netWifiAvailable ? "󰤭" : "󰖪";
        }
        if (netConnType === "ethernet") {
            return "󰈀";
        }
        if (netConnType === "wifi") {
            if (netSignal >= 75) return "󰤨";
            if (netSignal >= 50) return "󰤥";
            if (netSignal >= 25) return "󰤢";
            return "󰤟";
        }
        return netWifiAvailable ? "󰤯" : "󰖪";
    }
    readonly property color internetIconColor: (netConnType === "ethernet" || netConnType === "wifi")
        ? Theme.fg
        : Theme.grey

    component StatusIcon: Item {
        property string text: ""
        property color baseColor: Theme.fg

        width: root.iconSlotWidth
        height: root.iconSize + 4
        anchors.verticalCenter: parent.verticalCenter

        Text {
            anchors.centerIn: parent
            text: parent.text
            font.family: "JetBrainsMono Nerd Font Propo"
            font.pixelSize: root.iconSize
            color: hoverHandler.hovered ? Qt.lighter(parent.baseColor, 1.25) : parent.baseColor

            Behavior on color {
                ColorAnimation {
                    duration: 120
                }
            }
        }
    }

    Row {
        id: iconRow
        anchors.centerIn: parent
        spacing: root.iconSpacing

        StatusIcon {
            text: root.volumeIconText
            baseColor: root.volumeIconColor
        }

        /*
        StatusIcon {
            text: root.brightnessIconText
            baseColor: root.brightnessIconColor
        }
        */

        StatusIcon {
            text: root.internetIconText
            baseColor: root.internetIconColor
        }

        StatusIcon {
            visible: root.dndEnabled
            text: "󰪑"
            baseColor: Theme.accent
        }
    }

    Rectangle {
        id: activeIndicator
        anchors.horizontalCenter: iconRow.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 2
        opacity: root.active ? 1.0 : 0.0
        width: root.active ? iconRow.implicitWidth : 0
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
            ColorAnimation {
                duration: 120
            }
        }
    }

    HoverHandler {
        id: hoverHandler
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
