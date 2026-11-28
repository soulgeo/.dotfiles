import QtQuick
import Quickshell
import "../themes"

Text {
    id: root

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    font.family: "JetBrainsMono Nerd Font Propo"
    font.pixelSize: 13
    color: Theme.fg
    text: Qt.formatDateTime(clock.date, "hh:mm AP")
}
