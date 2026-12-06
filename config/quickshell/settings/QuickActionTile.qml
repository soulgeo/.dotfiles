import QtQuick
import QtQuick.Layouts
import "../themes"

Rectangle {
    id: root

    required property string title
    required property string icon
    property bool active: false
    property string subtitle: ""
    property string badgeText: ""
    property color activeIconColor: Theme.fg

    signal toggleClicked()
    signal menuClicked()

    Layout.fillWidth: true
    Layout.preferredWidth: 0
    Layout.preferredHeight: 62
    radius: 0
    color: Theme.bg2
    border.width: 1
    border.color: root.active ? Theme.accent_dim : Theme.grey

    Behavior on border.color {
        ColorAnimation {
            duration: 120
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 1
        spacing: 0

        // Top row: Toggle On/Off button | Arrow button
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 34
            spacing: 0

            // Toggle On/Off button
            Rectangle {
                id: toggleBtn
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 0
                color: root.active
                    ? (toggleMouse.containsMouse ? Theme.accent : Theme.accent_dim)
                    : (toggleMouse.containsMouse ? Theme.bg : "transparent")

                Behavior on color {
                    ColorAnimation {
                        duration: 120
                    }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 8
                    spacing: 6

                    Text {
                        text: root.icon
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 15
                        color: root.active ? root.activeIconColor : Theme.grey
                        verticalAlignment: Text.AlignVCenter

                        Behavior on color {
                            ColorAnimation {
                                duration: 120
                            }
                        }
                    }

                    Text {
                        text: root.active ? "On" : "Off"
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                        color: root.active ? Theme.fg : Theme.grey
                        Layout.fillWidth: true
                        verticalAlignment: Text.AlignVCenter

                        Behavior on color {
                            ColorAnimation {
                                duration: 120
                            }
                        }
                    }
                }

                MouseArea {
                    id: toggleMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.toggleClicked()
                }
            }

            Rectangle {
                Layout.preferredWidth: 1
                Layout.fillHeight: true
                color: Theme.bg
            }

            // Arrow button to open submenu
            Rectangle {
                id: arrowBtn
                Layout.preferredWidth: 32
                Layout.fillHeight: true
                radius: 0
                color: arrowMouse.containsMouse ? Theme.bg : "transparent"

                Behavior on color {
                    ColorAnimation {
                        duration: 120
                    }
                }

                Text {
                    anchors.centerIn: parent
                    text: "󰅂"
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 15
                    color: arrowMouse.containsMouse ? Theme.fg : (root.active ? Theme.fg : Theme.grey)

                    Behavior on color {
                        ColorAnimation {
                            duration: 120
                        }
                    }
                }

                MouseArea {
                    id: arrowMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.menuClicked()
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Theme.bg
        }

        // Bottom info row: Title + status/badge
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 8
                spacing: 6

                Text {
                    text: root.title
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    color: Theme.fg
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    verticalAlignment: Text.AlignVCenter
                }

                Text {
                    visible: root.subtitle !== ""
                    text: root.subtitle
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 10
                    color: Theme.grey
                    elide: Text.ElideRight
                    Layout.maximumWidth: 56
                    verticalAlignment: Text.AlignVCenter
                }

                Rectangle {
                    visible: root.badgeText !== ""
                    Layout.preferredWidth: badgeLabel.implicitWidth + 8
                    Layout.preferredHeight: 16
                    radius: 0
                    color: Theme.bg
                    border.width: 1
                    border.color: Theme.accent_dim

                    Text {
                        id: badgeLabel
                        anchors.centerIn: parent
                        text: root.badgeText
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 9
                        font.weight: Font.DemiBold
                        color: Theme.accent
                    }
                }
            }
        }
    }
}
