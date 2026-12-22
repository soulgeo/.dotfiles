import QtQuick
import QtQuick.Layouts
import "../../themes"

Rectangle {
    id: replyBox

    required property var notification
    property bool isPopup: true
    readonly property bool inputActiveFocus: replyInput.activeFocus

    signal focusChangedByUser(bool focused)
    signal replySent()

    Layout.fillWidth: true
    Layout.preferredHeight: 32
    radius: 0
    color: replyBox.isPopup ? Theme.bg2 : Theme.bg
    border.width: 1
    border.color: replyInput.activeFocus ? Theme.accent : Theme.grey

    Behavior on border.color {
        ColorAnimation {
            duration: 120
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 8
        anchors.rightMargin: 6
        spacing: 6

        TextInput {
            id: replyInput
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            color: Theme.fg
            font.family: "JetBrainsMono Nerd Font Propo"
            font.pixelSize: 12
            clip: true
            selectByMouse: true
            selectionColor: Theme.accent_dim
            selectedTextColor: Theme.fg

            Text {
                anchors.fill: parent
                verticalAlignment: Text.AlignVCenter
                text: (replyBox.notification && replyBox.notification.inlineReplyPlaceholder)
                    ? replyBox.notification.inlineReplyPlaceholder
                    : "Reply..."
                color: Theme.grey
                font.family: "JetBrainsMono Nerd Font Propo"
                font.pixelSize: 12
                elide: Text.ElideRight
                visible: !replyInput.text && !replyInput.inputMethodComposing
            }

            onActiveFocusChanged: {
                replyBox.focusChangedByUser(activeFocus);
            }

            Keys.onEscapePressed: (event) => {
                replyInput.focus = false;
                event.accepted = true;
            }

            Keys.onReturnPressed: (event) => {
                sendReply();
                event.accepted = true;
            }

            Keys.onEnterPressed: (event) => {
                sendReply();
                event.accepted = true;
            }

            function sendReply(): void {
                const msg = replyInput.text;
                if (!msg || msg.trim() === "" || !replyBox.notification) return;
                replyBox.notification.sendInlineReply(msg);
                replyInput.text = "";
                replyInput.focus = false;
                replyBox.replySent();
            }
        }

        Rectangle {
            Layout.preferredWidth: 22
            Layout.preferredHeight: 22
            Layout.alignment: Qt.AlignVCenter
            color: "transparent"

            Text {
                anchors.centerIn: parent
                text: "󰒊"
                font.family: "JetBrainsMono Nerd Font Propo"
                font.pixelSize: 13
                color: replyInput.text.trim() !== ""
                    ? (sendMouse.containsMouse ? Theme.accent : Theme.fg)
                    : Theme.grey

                Behavior on color {
                    ColorAnimation {
                        duration: 120
                    }
                }
            }

            MouseArea {
                id: sendMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: replyInput.sendReply()
            }
        }
    }
}
