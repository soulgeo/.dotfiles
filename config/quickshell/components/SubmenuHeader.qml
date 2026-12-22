import QtQuick
import QtQuick.Layouts
import "../themes"

ColumnLayout {
    id: root

    required property string title
    property alias statusContent: statusSlot.data
    default property alias rightContent: rightSlot.data

    signal backRequested()

    Layout.fillWidth: true
    spacing: 10

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        IconButton {
            icon: "󰁍"
            onClicked: root.backRequested()
        }

        Text {
            text: root.title
            font.family: "JetBrainsMono Nerd Font Propo"
            font.pixelSize: 13
            font.weight: Font.DemiBold
            color: Theme.fg
            verticalAlignment: Text.AlignVCenter
        }

        RowLayout {
            id: statusSlot
            spacing: 8
            visible: children.length > 0
        }

        Item {
            Layout.fillWidth: true
        }

        RowLayout {
            id: rightSlot
            spacing: 8
        }
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 1
        color: Theme.bg2
    }
}
