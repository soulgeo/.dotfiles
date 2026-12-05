import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../components"
import "../themes"

ColumnLayout {
    id: brightnessRoot
    spacing: 8

    property int i2cBus: 7
    property int brightness: 50
    property int pendingValue: -1
    property bool initialized: false

    Process {
        id: getProc
        running: true
        command: ["ddcutil", "--bus", brightnessRoot.i2cBus.toString(), "--terse", "getvcp", "10"]

        stdout: SplitParser {
            onRead: data => {
                const parts = data.trim().split(/\s+/)
                if (parts.length >= 4 && !brightnessSlider.pressed) {
                    const val = parseInt(parts[3], 10)
                    if (!isNaN(val)) {
                        brightnessRoot.brightness = val
                        brightnessSlider.value = val
                        brightnessRoot.initialized = true
                    }
                }
            }
        }
    }

    Process {
        id: setProc
        onExited: {
            if (brightnessRoot.pendingValue !== -1) {
                const next = brightnessRoot.pendingValue
                brightnessRoot.pendingValue = -1
                brightnessRoot.applyBrightness(next)
            }
        }
    }

    function applyBrightness(val) {
        const clamped = Math.max(0, Math.min(100, Math.round(val)))
        if (setProc.running) {
            brightnessRoot.pendingValue = clamped
            return
        }
        setProc.command = [
            "ddcutil",
            "--bus", brightnessRoot.i2cBus.toString(),
            "--noverify",
            "setvcp", "10", clamped.toString()
        ]
        setProc.running = true
    }

    Timer {
        id: dragTimer
        interval: 60
        repeat: false
        onTriggered: brightnessRoot.applyBrightness(brightnessSlider.value)
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        // Matching fixed-width wrapper for the brightness icon
        Item {
            Layout.preferredWidth: 24
            Layout.preferredHeight: 20

            Text {
                anchors.centerIn: parent
                property int savedBrightness: 50
                readonly property bool isOff: brightnessRoot.brightness <= 0

                text: isOff ? "󰃞" : (brightnessRoot.brightness < 50 ? "󰃝" : "󰃟")
                color: isOff ? Theme.grey : Theme.fg
                font.family: "JetBrainsMono Nerd Font Propo"
                font.pixelSize: 16
                font.weight: Font.Medium

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (brightnessRoot.brightness > 0) {
                            parent.savedBrightness = brightnessRoot.brightness
                            brightnessRoot.brightness = 0
                            brightnessSlider.value = 0
                            brightnessRoot.applyBrightness(0)
                        } else {
                            const target = parent.savedBrightness > 0 ? parent.savedBrightness : 50
                            brightnessRoot.brightness = target
                            brightnessSlider.value = target
                            brightnessRoot.applyBrightness(target)
                        }
                    }
                }
            }
        }

        StyledSlider {
            id: brightnessSlider
            Layout.preferredWidth: 0
            Layout.fillWidth: true
            from: 0
            to: 100
            stepSize: 1
            muted: brightnessRoot.brightness <= 0
            value: 50

            onValueChanged: {
                if (!brightnessRoot.initialized)
                    return
                brightnessRoot.brightness = Math.round(value)
                if (pressed) {
                    dragTimer.restart()
                }
            }

            onPressedChanged: {
                if (!pressed) {
                    dragTimer.stop()
                    brightnessRoot.applyBrightness(value)
                }
            }
        }

        Text {
            text: brightnessRoot.brightness + "%"
            color: Theme.grey
            font.family: "JetBrainsMono Nerd Font Propo"
            font.pixelSize: 12
            Layout.preferredWidth: 30
            horizontalAlignment: Text.AlignRight
        }
    }
}
