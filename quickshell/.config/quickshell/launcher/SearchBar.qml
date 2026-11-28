import QtQuick
import QtQuick.Layouts
import "../themes"

Rectangle {
    id: root

    property alias text: input.text
    property string placeholderText: "Search..."
    property bool focused: false

    // Internal timestamp for detecting 'jk' escape chord in insert mode
    property real lastJTime: 0

    signal insertModeEntered()
    signal normalModeRequested()
    signal submitted()
    signal navigationKeyPressed(var event)

    function focusInput() {
        input.forceActiveFocus();
    }

    function clear() {
        input.text = "";
    }

    implicitHeight: 42
    radius: 0
    color: Theme.bg2
    border.color: root.focused ? Theme.accent : Theme.grey
    border.width: 1

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        spacing: 8

        TextInput {
            id: input
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            color: Theme.fg
            font.family: "JetBrainsMono Nerd Font Propo"
            font.pixelSize: 13
            clip: true
            selectByMouse: true
            selectionColor: Theme.accent_dim
            selectedTextColor: Theme.fg

            Text {
                anchors.fill: parent
                verticalAlignment: Text.AlignVCenter
                text: root.placeholderText
                color: Theme.grey
                font.family: "JetBrainsMono Nerd Font Propo"
                font.pixelSize: 12
                visible: !input.text && !input.inputMethodComposing
            }

            onActiveFocusChanged: {
                if (activeFocus) {
                    root.insertModeEntered();
                }
            }

            Keys.onEscapePressed: (event) => {
                root.normalModeRequested();
                event.accepted = true;
            }

            Keys.onPressed: (event) => {
                if (event.key === Qt.Key_J) {
                    root.lastJTime = Date.now();
                } else if (event.key === Qt.Key_K) {
                    const now = Date.now();
                    if (now - root.lastJTime < 280) {
                        event.accepted = true;
                        root.lastJTime = 0;
                        const pos = input.cursorPosition;
                        if (pos > 0 && input.text.charAt(pos - 1).toLowerCase() === 'j') {
                            input.text = input.text.slice(0, pos - 1) + input.text.slice(pos);
                            input.cursorPosition = Math.max(0, pos - 1);
                        } else if (input.text.slice(-1).toLowerCase() === 'j') {
                            input.text = input.text.slice(0, -1);
                        }
                        root.normalModeRequested();
                        return;
                    }
                } else {
                    root.lastJTime = 0;
                }

                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    root.submitted();
                    event.accepted = true;
                } else if (
                    event.key === Qt.Key_Down ||
                    event.key === Qt.Key_Up ||
                    event.key === Qt.Key_Left ||
                    event.key === Qt.Key_Right
                ) {
                    root.navigationKeyPressed(event);
                }
            }
        }

        // Clear button
        Text {
            text: "󰅖"
            font.family: "JetBrainsMono Nerd Font Propo"
            font.pixelSize: 14
            color: clearMouse.containsMouse ? Theme.fg : Theme.grey
            visible: input.text.length > 0
            Layout.alignment: Qt.AlignVCenter

            MouseArea {
                id: clearMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    input.text = "";
                    root.normalModeRequested();
                }
            }
        }
    }
}
