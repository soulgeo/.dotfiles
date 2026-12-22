import QtQuick
import QtQuick.Layouts
import "../../themes"

Rectangle {
    id: weatherBox

    required property var weatherService

    color: Theme.bg2
    border.width: 1
    border.color: weatherHover.hovered
        ? Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.3)
        : Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.12)

    Behavior on border.color {
        ColorAnimation { duration: 120 }
    }

    HoverHandler {
        id: weatherHover
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: weatherBox.weatherService.refresh()
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 6
        visible: weatherBox.weatherService.hasData

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Text {
                text: weatherBox.weatherService.weatherIcon
                font.family: "JetBrainsMono Nerd Font Propo"
                font.pixelSize: 30
                color: Theme.accent
                Layout.alignment: Qt.AlignVCenter
            }

            Text {
                text: `${weatherBox.weatherService.tempC}°C`
                font.family: "JetBrainsMono Nerd Font Propo"
                font.pixelSize: 32
                font.weight: Font.DemiBold
                color: Theme.fg
                Layout.alignment: Qt.AlignVCenter
            }

            Item { Layout.fillWidth: true }

            ColumnLayout {
                spacing: 1
                Layout.alignment: Qt.AlignVCenter

                Text {
                    text: `${weatherBox.weatherService.maxTempC}° / ${weatherBox.weatherService.minTempC}°`
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 11
                    color: Theme.grey
                    Layout.alignment: Qt.AlignRight
                }

                Text {
                    text: `Feels ${weatherBox.weatherService.feelsLikeC}°C`
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 11
                    color: Theme.grey
                    Layout.alignment: Qt.AlignRight
                }
            }
        }

        Text {
            text: weatherBox.weatherService.condition
            font.family: "JetBrainsMono Nerd Font Propo"
            font.pixelSize: 15
            color: Theme.fg
            elide: Text.ElideRight
            Layout.fillWidth: true
        }

        Item { Layout.fillHeight: true }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                text: `󰍎 ${weatherBox.weatherService.locationName}`
                font.family: "JetBrainsMono Nerd Font Propo"
                font.pixelSize: 11
                color: Theme.grey
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            Text {
                text: `󰖎 ${weatherBox.weatherService.humidity}%  󰖝 ${weatherBox.weatherService.windKmph}km/h`
                font.family: "JetBrainsMono Nerd Font Propo"
                font.pixelSize: 11
                color: Theme.grey
            }
        }
    }

    // Loading / Error Fallback inside Weather Box
    ColumnLayout {
        anchors.centerIn: parent
        spacing: 6
        visible: !weatherBox.weatherService.hasData

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: weatherBox.weatherService.loading ? "󰖐" : "󰖪"
            font.family: "JetBrainsMono Nerd Font Propo"
            font.pixelSize: 24
            color: Theme.grey
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: weatherBox.weatherService.loading
                ? "Loading weather..."
                : (weatherBox.weatherService.errorText || "Click to load weather")
            font.family: "JetBrainsMono Nerd Font Propo"
            font.pixelSize: 11
            color: Theme.grey
        }
    }
}
