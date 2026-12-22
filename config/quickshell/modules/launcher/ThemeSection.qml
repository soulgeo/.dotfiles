import QtQuick
import QtQuick.Layouts
import "../../themes"

ColumnLayout {
    id: sectionRoot

    required property string sectionKey
    required property var themes
    required property bool expanded
    required property bool headerSelected
    required property int selectedCardIndex
    required property int themeColumns
    required property int sectionHeaderHeight
    required property int cardHeight

    readonly property string title: sectionKey === "dark" ? "Dark" : "Light"
    readonly property bool gridActive: visible && expanded && themes.length > 0

    readonly property alias headerItem: sectionHeader
    readonly property alias gridItem: themeGridView

    signal headerClicked(string sectionKey)
    signal cardHovered(string sectionKey, int index)
    signal cardActivated(string sectionKey, int index, string themeId)

    Layout.fillWidth: true
    spacing: gridActive ? 12 : 0

    Rectangle {
        id: sectionHeader

        Layout.fillWidth: true
        Layout.preferredHeight: sectionRoot.sectionHeaderHeight
        color: Theme.bg2
        border.width: sectionRoot.headerSelected ? 2 : 1
        border.color: sectionRoot.headerSelected ? Theme.fg : "transparent"
        z: 1

        Behavior on border.color {
            ColorAnimation {
                duration: 120
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10

            Text {
                text: sectionRoot.title
                font.family: "JetBrainsMono Nerd Font Propo"
                font.pixelSize: 12
                font.weight: Font.DemiBold
                color: (sectionRoot.headerSelected || headerMouse.containsMouse) ? Theme.fg : Theme.grey
                Layout.fillWidth: true

                Behavior on color {
                    ColorAnimation {
                        duration: 120
                    }
                }
            }

            Text {
                text: sectionRoot.themes.length
                font.family: "JetBrainsMono Nerd Font Propo"
                font.pixelSize: 10
                color: Theme.grey
            }

            Text {
                text: sectionRoot.expanded ? "󰅀" : "󰅂"
                font.pixelSize: 14
                color: (sectionRoot.headerSelected || headerMouse.containsMouse) ? Theme.fg : Theme.grey
            }
        }

        MouseArea {
            id: headerMouse
            anchors.fill: parent
            z: 10
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: sectionRoot.headerClicked(sectionRoot.sectionKey)
        }
    }

    GridView {
        id: themeGridView

        Layout.fillWidth: true
        Layout.preferredHeight: sectionRoot.gridActive
            ? Math.ceil(sectionRoot.themes.length / sectionRoot.themeColumns) * sectionRoot.cardHeight
            : 0
        visible: sectionRoot.gridActive
        interactive: false
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        cellWidth: Math.floor(width / sectionRoot.themeColumns)
        cellHeight: sectionRoot.cardHeight

        model: sectionRoot.themes

        delegate: ThemeCard {
            width: themeGridView.cellWidth
            height: themeGridView.cellHeight
            isSelected: sectionRoot.selectedCardIndex === index
            onHovered: sectionRoot.cardHovered(sectionRoot.sectionKey, index)
            onSelected: sectionRoot.cardActivated(sectionRoot.sectionKey, index, modelData.id)
        }
    }
}
