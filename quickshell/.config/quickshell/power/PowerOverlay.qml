import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../common"
import "../components"
import "../theme"

BaseOverlay {
    id: root

    cardWidth: 210
    cardHeight: 230
    alignment: "top-right"

    property int selectedIndex: 0

    readonly property int barWidth: 3
    readonly property int barHeight: 14
    readonly property int stretchedHeight: 28
    readonly property int halfDuration: 80

    readonly property var actions: [
        { label: "Shutdown", icon: "󰐥", color: Theme.accent, action: () => poweroffProc.running = true },
        { label: "Reboot", icon: "󰜉", color: Theme.success, action: () => rebootProc.running = true },
        { label: "Suspend", icon: "󰤄", color: Theme.warning_alt, action: () => suspendProc.running = true },
        { label: "Lock", icon: "", color: Theme.info, action: () => lockProc.running = true },
        { label: "Logout", icon: "󰗽", color: Theme.warning, action: () => logoutProc.running = true }
    ]

    function indicatorYForIndex(idx) {
        const item = actionRepeater.itemAt(idx);
        if (!item) return 0;
        const rowCenterY = menuColumn.y + item.y + item.height / 2;
        return rowCenterY - barHeight / 2;
    }

    function indicatorX() {
        const item = actionRepeater.itemAt(0);
        const rowLeftMargin = item ? item.contentLeftMargin : 10;
        return menuColumn.x + rowLeftMargin;
    }

    function snapIndicatorToSelected() {
        if (selectedIndex < 0 || selectedIndex >= actions.length) {
            verticalIndicator.visible = false;
            return;
        }
        verticalIndicator.x = indicatorX();
        verticalIndicator.snapTo(indicatorYForIndex(selectedIndex));
    }

    onIsOpenChanged: {
        if (isOpen) {
            selectedIndex = 0;
            Qt.callLater(snapIndicatorToSelected);
        } else {
            verticalIndicator.visible = false;
        }
    }

    onSelectedIndexChanged: {
        if (!isOpen || selectedIndex < 0 || selectedIndex >= actions.length) return;
        verticalIndicator.x = indicatorX();
        verticalIndicator.moveTo(indicatorYForIndex(selectedIndex));
    }

    onKeyPressed: (event) => {
        if (event.key === Qt.Key_J || event.key === Qt.Key_Down) {
            root.selectedIndex = (root.selectedIndex + 1) % actions.length;
            event.accepted = true;
        } else if (event.key === Qt.Key_K || event.key === Qt.Key_Up) {
            root.selectedIndex = (root.selectedIndex - 1 + actions.length) % actions.length;
            event.accepted = true;
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            if (root.selectedIndex >= 0 && root.selectedIndex < actions.length) {
                root.closeRequested();
                actions[root.selectedIndex].action();
            }
            event.accepted = true;
        }
    }

    Process { id: poweroffProc; command: ["systemctl", "poweroff"] }
    Process { id: rebootProc; command: ["systemctl", "reboot"] }
    Process { id: suspendProc; command: ["systemctl", "suspend"] }
    Process { id: lockProc; command: ["loginctl", "lock-session"] }
    Process { id: logoutProc; command: ["hyprctl", "dispatch", "exit"] }

    ColumnLayout {
        id: menuColumn
        anchors.fill: parent
        anchors.margins: 12
        spacing: 6

        Repeater {
            id: actionRepeater
            model: root.actions

            Rectangle {
                id: btn
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 0

                readonly property bool isSelected: root.selectedIndex === index
                readonly property int contentLeftMargin: 10

                color: "transparent"
                border.width: 0

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: btn.contentLeftMargin
                    anchors.rightMargin: 10
                    spacing: 10

                    // Spacer preserving alignment where the moving vertical indicator sits
                    Item {
                        Layout.preferredWidth: root.barWidth
                        Layout.preferredHeight: root.barHeight
                    }

                    Item {
                        Layout.preferredWidth: 22
                        Layout.preferredHeight: 22
                        Layout.alignment: Qt.AlignVCenter

                        Text {
                            anchors.centerIn: parent
                            text: modelData.icon
                            font.family: "JetBrainsMono Nerd Font Propo"
                            font.pixelSize: 16
                            color: modelData.color
                        }
                    }

                    Text {
                        text: modelData.label
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 13
                        font.weight: btn.isSelected ? Font.DemiBold : Font.Normal
                        color: btn.isSelected ? modelData.color : Theme.fg
                        Layout.fillWidth: true
                        verticalAlignment: Text.AlignVCenter

                        Behavior on color {
                            ColorAnimation {
                                duration: root.halfDuration * 2
                            }
                        }
                    }
                }

                MouseArea {
                    id: btnMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: root.selectedIndex = index
                    onClicked: {
                        root.closeRequested();
                        modelData.action();
                    }
                }
            }
        }
    }

    StretchIndicator {
        id: verticalIndicator
        orientation: "vertical"
        thickness: root.barWidth
        compactLength: root.barHeight
        stretchedLength: root.stretchedHeight
        halfDuration: root.halfDuration
        indicatorColor: Theme.fg
        x: root.indicatorX()
    }
}
