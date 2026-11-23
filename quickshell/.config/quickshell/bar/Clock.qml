import QtQuick
import Quickshell

Text {
    id: root

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    font.family: "JetBrainsMono Nerd Font Propo"
    font.pixelSize: 13
    color: "#EEEEEE"
    text: Qt.formatDateTime(clock.date, " hh:mm AP")
}
