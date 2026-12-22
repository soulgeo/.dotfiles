import QtQuick
import QtQuick.Layouts
import "../../components"
import "../../themes"

ColumnLayout {
    id: brightnessRoot
    spacing: 8

    required property var brightnessService

    readonly property int brightness: brightnessService ? brightnessService.brightness : 50

    Connections {
        target: brightnessRoot.brightnessService

        function onBrightnessChanged() {
            if (!brightnessSlider.pressed && brightnessRoot.brightnessService) {
                brightnessSlider.value = brightnessRoot.brightnessService.brightness
            }
        }
    }

    Component.onCompleted: {
        if (brightnessRoot.brightnessService) {
            brightnessSlider.value = brightnessRoot.brightnessService.brightness
        }
    }

    Timer {
        id: dragTimer
        interval: 60
        repeat: false
        onTriggered: {
            if (brightnessRoot.brightnessService) {
                brightnessRoot.brightnessService.applyBrightness(brightnessSlider.value)
            }
        }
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
                        if (!brightnessRoot.brightnessService)
                            return
                        if (brightnessRoot.brightness > 0) {
                            parent.savedBrightness = brightnessRoot.brightness
                            brightnessSlider.value = 0
                            brightnessRoot.brightnessService.setBrightness(0)
                        } else {
                            const target = parent.savedBrightness > 0 ? parent.savedBrightness : 50
                            brightnessSlider.value = target
                            brightnessRoot.brightnessService.setBrightness(target)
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

            onMoved: {
                if (!brightnessRoot.brightnessService)
                    return
                brightnessRoot.brightnessService.updatePreview(value)
                if (pressed) {
                    dragTimer.restart()
                } else {
                    dragTimer.stop()
                    brightnessRoot.brightnessService.applyBrightness(value)
                }
            }

            onPressedChanged: {
                if (!brightnessRoot.brightnessService)
                    return
                brightnessRoot.brightnessService.dragging = pressed
                if (!pressed) {
                    dragTimer.stop()
                    brightnessRoot.brightnessService.setBrightness(value)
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
