import QtQuick
import QtQuick.Layouts
import "../../themes"

Flow {
    id: actionsFlow

    required property var actions
    required property real maxButtonWidth
    property bool isPopup: true

    signal actionInvoked(var action)

    Layout.fillWidth: true
    Layout.preferredHeight: implicitHeight
    spacing: 6

    Repeater {
        model: actionsFlow.actions

        delegate: Rectangle {
            required property var modelData

            width: Math.min(actionsFlow.maxButtonWidth, actionText.implicitWidth + 18)
            height: 26
            radius: 0
            color: actionMouse.containsMouse ? Theme.accent_dim : (actionsFlow.isPopup ? Theme.bg2 : Theme.bg)
            border.width: 1
            border.color: actionMouse.containsMouse ? Theme.accent : Theme.grey

            Behavior on color {
                ColorAnimation {
                    duration: 120
                }
            }

            Behavior on border.color {
                ColorAnimation {
                    duration: 120
                }
            }

            Text {
                id: actionText
                anchors.centerIn: parent
                width: Math.min(implicitWidth, actionsFlow.maxButtonWidth - 18)
                text: modelData.text || ""
                font.family: "JetBrainsMono Nerd Font Propo"
                font.pixelSize: 11
                font.weight: Font.Medium
                color: Theme.fg
                elide: Text.ElideRight
                horizontalAlignment: Text.AlignHCenter
            }

            MouseArea {
                id: actionMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: actionsFlow.actionInvoked(modelData)
            }
        }
    }
}
