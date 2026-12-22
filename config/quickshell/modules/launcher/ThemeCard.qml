import QtQuick
import QtQuick.Layouts
import "../../themes"

Item {
    id: cardDelegate

    required property var modelData
    required property int index
    property bool isSelected: false

    signal hovered()
    signal selected()

    readonly property bool isActiveTheme: Theme.currentTheme === modelData.id
    readonly property var c: modelData.colors || {}
    readonly property var swatchColors: [
        c.red || Theme.red,
        c.orange || Theme.orange,
        c.yellow || Theme.yellow,
        c.green || Theme.green,
        c.blue || Theme.blue,
        c.purple || Theme.purple
    ]

    Rectangle {
        id: themeCard
        anchors.fill: parent
        anchors.margins: 4
        color: cardDelegate.c.bg || Theme.bg2
        border.width: cardDelegate.isSelected ? 2 : 1
        border.color: cardDelegate.isSelected ? Theme.fg : Theme.bg2

        Behavior on border.color {
            ColorAnimation {
                duration: 120
            }
        }

        // Top-right dot indicator for the currently active theme
        Rectangle {
            width: 6
            height: 6
            radius: 3
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.topMargin: 6
            anchors.rightMargin: 6
            color: cardDelegate.c.accent || Theme.accent
            visible: cardDelegate.isActiveTheme
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 8
            spacing: 8

            // Centered row of 6 color palette circles
            Row {
                Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
                Layout.topMargin: 6
                spacing: 5

                Repeater {
                    model: cardDelegate.swatchColors

                    delegate: Rectangle {
                        required property color modelData
                        width: 10
                        height: 10
                        radius: 5
                        color: modelData
                    }
                }
            }

            // Theme Name
            Text {
                text: cardDelegate.modelData.name || cardDelegate.modelData.id || ""
                font.family: "JetBrainsMono Nerd Font Propo"
                font.pixelSize: 11
                font.weight: (cardDelegate.isSelected || cardDelegate.isActiveTheme) ? Font.DemiBold : Font.Normal
                color: cardDelegate.isSelected
                    ? (cardDelegate.c.fg || Theme.fg)
                    : (cardDelegate.c.grey || Theme.grey)
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: cardDelegate.hovered()
            onClicked: cardDelegate.selected()
        }
    }
}
