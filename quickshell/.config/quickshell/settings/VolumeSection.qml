import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Services.Pipewire

ColumnLayout {
    id: root
    spacing: 8

    PwObjectTracker {
        objects: [ Pipewire.defaultAudioSink ]
    }

    readonly property var audioSink: Pipewire.defaultAudioSink

    RowLayout {
        Layout.fillWidth: true

        // Clickable mute toggle icon/label
        Text {
            readonly property bool muted: root.audioSink?.audio?.muted ?? false
            text: muted ? "󰝟  Volume (Muted)" : "󰕾  Volume"
            color: muted ? "#f87171" : "#e4e4e7"
            font.family: "JetBrainsMono Nerd Font Propo"
            font.pixelSize: 13
            font.weight: Font.Medium

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (root.audioSink?.audio) {
                        root.audioSink.audio.muted = !root.audioSink.audio.muted
                    }
                }
            }
        }

        Item { Layout.fillWidth: true }

        // Live percentage readout
        Text {
            readonly property real vol: root.audioSink?.audio?.volume ?? 0
            text: Math.round(vol * 100) + "%"
            color: "#a1a1aa"
            font.family: "JetBrainsMono Nerd Font Propo"
            font.pixelSize: 12
        }
    }

    // Custom styled volume slider
    Slider {
        id: volumeSlider
        Layout.fillWidth: true
        from: 0.0
        to: 1.0
        stepSize: 0.01

        // Sync from PipeWire when not actively dragging
        value: root.audioSink?.audio?.volume ?? 0

        onMoved: {
            if (root.audioSink?.audio) {
                root.audioSink.audio.volume = value
                if (root.audioSink.audio.muted && value > 0) {
                    root.audioSink.audio.muted = false
                }
            }
        }

        background: Rectangle {
            x: volumeSlider.leftPadding
            y: volumeSlider.topPadding + volumeSlider.availableHeight / 2 - height / 2
            implicitWidth: 200
            implicitHeight: 6
            width: volumeSlider.availableWidth
            height: implicitHeight
            radius: 3
            color: "#27272a"

            Rectangle {
                width: volumeSlider.visualPosition * parent.width
                height: parent.height
                radius: 3
                color: (root.audioSink?.audio?.muted ?? false) ? "#71717a" : "#89b4fa"
            }
        }

        handle: Rectangle {
            x: volumeSlider.leftPadding + volumeSlider.visualPosition * (volumeSlider.availableWidth - width)
            y: volumeSlider.topPadding + volumeSlider.availableHeight / 2 - height / 2
            implicitWidth: 16
            implicitHeight: 16
            radius: 8
            color: volumeSlider.pressed ? "#b4befe" : "#cdd6f4"
        }
    }
}
