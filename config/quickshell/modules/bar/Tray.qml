import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import "../../themes"

Rectangle {
    id: root
    height: 26
    radius: 13
    color: isExpanded ? Theme.bg2 : "transparent"
    clip: true

    property bool menuOpen: false
    property bool isExpanded: (trayHover.hovered || menuOpen) && SystemTray.items.values.length > 0

    implicitWidth: isExpanded ? (trayRow.implicitWidth + 20) : (chevronIcon.implicitWidth + 20)

    Behavior on implicitWidth {
        NumberAnimation {
            duration: 180
            easing.type: Easing.InOutCubic
        }
    }

    HoverHandler {
        id: trayHover
    }

    Row {
        id: trayRow
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.leftMargin: 8
        spacing: 12

        Text {
            id: chevronIcon
            anchors.verticalCenter: parent.verticalCenter
            font.family: "JetBrainsMono Nerd Font Propo"
            font.pixelSize: 13
            color: SystemTray.items.values.length > 0 ? Theme.fg : Theme.grey
            text: root.isExpanded ? "" : ""
        }

        Repeater {
            model: SystemTray.items

            Item {
                id: trayDelegate
                required property SystemTrayItem modelData
                width: 18
                height: 18
                anchors.verticalCenter: parent.verticalCenter

                IconImage {
                    anchors.fill: parent
                    source: trayDelegate.modelData.icon
                }

                QsMenuAnchor {
                    id: menuAnchor
                    menu: trayDelegate.modelData.menu
                    anchor.item: trayDelegate
                    anchor.rect: Qt.rect(0, trayDelegate.height + 6, trayDelegate.width, 1)

                    onVisibleChanged: {
                        root.menuOpen = visible;
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onClicked: mouse => {
                        if (mouse.button === Qt.LeftButton) {
                            if (trayDelegate.modelData.onlyMenu && trayDelegate.modelData.hasMenu) {
                                menuAnchor.open();
                            } else {
                                trayDelegate.modelData.activate();
                            }
                        } else if (mouse.button === Qt.MiddleButton) {
                            trayDelegate.modelData.secondaryActivate();
                        } else if (mouse.button === Qt.RightButton) {
                            if (trayDelegate.modelData.hasMenu) {
                                menuAnchor.open();
                            } else {
                                trayDelegate.modelData.activate();
                            }
                        }
                    }
                }
            }
        }
    }
}
