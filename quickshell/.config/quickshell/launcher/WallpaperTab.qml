import QtQuick
import QtQuick.Layouts
import "../themes"

Item {
    id: root

    readonly property bool supportsInsertMode: false

    function reset() {}
    function onClosed() {}
    function handleNormalKey(event) {}

    ColumnLayout {
        anchors.centerIn: parent
        spacing: 10

        Text {
            text: "󰸉"
            font.family: "JetBrainsMono Nerd Font Propo"
            font.pixelSize: 32
            color: Theme.accent
            Layout.alignment: Qt.AlignHCenter
        }

        Text {
            text: "Wallpaper Picker"
            font.family: "JetBrainsMono Nerd Font Propo"
            font.pixelSize: 14
            font.weight: Font.DemiBold
            color: Theme.fg
            Layout.alignment: Qt.AlignHCenter
        }

        Text {
            text: "Coming soon"
            font.family: "JetBrainsMono Nerd Font Propo"
            font.pixelSize: 12
            color: Theme.grey
            Layout.alignment: Qt.AlignHCenter
        }
    }
}
