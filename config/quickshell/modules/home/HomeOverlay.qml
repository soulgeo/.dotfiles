import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../components"
import "../../services"
import "../../themes"

BaseOverlay {
    id: root

    required property var mpdService

    cardWidth: 700
    cardHeight: 332
    alignment: "top-center"

    WeatherService {
        id: weatherService
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    onIsOpenChanged: {
        if (isOpen) {
            weatherService.refreshIfStale();
            musicPlayerPanel.sync();
        }
    }

    onKeyPressed: (event) => {
        if (event.key === Qt.Key_Q) {
            root.closeRequested();
            event.accepted = true;
        } else if (event.key === Qt.Key_Space && mpdService) {
            mpdService.togglePlaying();
            event.accepted = true;
        } else if (event.key === Qt.Key_N && mpdService) {
            mpdService.next();
            event.accepted = true;
        } else if (event.key === Qt.Key_P && mpdService) {
            mpdService.previous();
            event.accepted = true;
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 20

        // Left Column: Time, Date, Weather
        ColumnLayout {
            Layout.preferredWidth: 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 4

            Text {
                id: bigClockText
                text: Qt.formatDateTime(clock.date, "HH:mm")
                font.family: "JetBrainsMono Nerd Font Propo"
                font.pixelSize: 52
                font.weight: Font.Bold
                color: Theme.fg
                Layout.fillWidth: true
            }

            Text {
                id: dateText
                text: Qt.formatDateTime(clock.date, "dddd, MMM d")
                font.family: "JetBrainsMono Nerd Font Propo"
                font.pixelSize: 15
                color: Theme.grey
                Layout.fillWidth: true
                Layout.bottomMargin: 10
            }

            WeatherCard {
                Layout.fillWidth: true
                Layout.fillHeight: true
                weatherService: weatherService
            }
        }

        // Vertical Divider
        Rectangle {
            Layout.preferredWidth: 1
            Layout.fillHeight: true
            color: Theme.bg2
        }

        // Right Column: MPD Music Player
        MusicPlayerPanel {
            id: musicPlayerPanel
            Layout.preferredWidth: 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            isOpen: root.isOpen
            mpdService: root.mpdService
            onCloseRequested: root.closeRequested()
        }
    }
}
