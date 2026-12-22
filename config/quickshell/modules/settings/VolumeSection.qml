import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import "../../components"
import "../../themes"

ColumnLayout {
    id: volumeRoot
    spacing: 8

    PwObjectTracker {
        objects: [ Pipewire.defaultAudioSink ]
    }

    readonly property var audioSink: Pipewire.defaultAudioSink
    readonly property bool isMuted: audioSink?.audio?.muted ?? false

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        // Fixed-width wrapper so the speaker and brightness icons occupy identical space
        Item {
            Layout.preferredWidth: 24
            Layout.preferredHeight: 20

            Text {
                anchors.centerIn: parent
                readonly property bool muted: volumeRoot.audioSink?.audio?.muted ?? false
                text: muted ? "󰝟" : "󰕾"
                color: muted ? Theme.warning : Theme.fg
                font.family: "JetBrainsMono Nerd Font Propo"
                font.pixelSize: 16
                font.weight: Font.Medium

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (volumeRoot.audioSink?.audio) {
                            volumeRoot.audioSink.audio.muted = !volumeRoot.audioSink.audio.muted
                        }
                    }
                }
            }
        }

        StyledSlider {
            id: volumeSlider
            Layout.fillWidth: true
            from: 0.0
            to: 1.0
            stepSize: 0.01
            muted: volumeRoot.audioSink?.audio?.muted ?? false
            value: volumeRoot.audioSink?.audio?.volume ?? 0

            onMoved: {
                if (volumeRoot.audioSink?.audio) {
                    volumeRoot.audioSink.audio.volume = value
                    if (volumeRoot.audioSink.audio.muted && value > 0) {
                        volumeRoot.audioSink.audio.muted = false
                    }
                }
            }
        }

        Text {
            readonly property real vol: volumeRoot.audioSink?.audio?.volume ?? 0
            text: Math.round(vol * 100) + "%"
            color: Theme.grey
            font.family: "JetBrainsMono Nerd Font Propo"
            font.pixelSize: 12
            Layout.preferredWidth: 30
            horizontalAlignment: Text.AlignRight
        }
    }
}
