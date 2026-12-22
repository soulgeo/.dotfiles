import QtQuick
import "../../components"
import "../../themes"

Item {
    id: root

    property var tabsModel: []
    property int activeTab: 0
    property bool isOpen: false

    property int barWidth: 3
    property int barHeight: 10
    property int stretchedHeight: 30
    property int halfDuration: 80
    property int tabButtonHeight: 42

    signal tabSelected(int index)

    function indicatorYForIndex(idx) {
        if (idx < 0 || idx >= root.tabsModel.length) return 0;
        const stride = root.tabButtonHeight + tabColumn.spacing;
        const itemCenterInRailY = (idx * stride) + (root.tabButtonHeight / 2);
        return tabColumn.y + itemCenterInRailY - root.barHeight / 2;
    }

    function syncIndicator(snap) {
        if (!root.isOpen) {
            tabIndicator.visible = false;
            return;
        }
        tabIndicator.x = 2;
        const targetY = indicatorYForIndex(root.activeTab);
        if (snap || !tabIndicator.visible) {
            tabIndicator.snapTo(targetY);
        } else {
            tabIndicator.moveTo(targetY);
        }
    }

    function hideIndicator() {
        tabIndicator.visible = false;
    }

    // Right vertical divider
    Rectangle {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.topMargin: 14
        anchors.bottomMargin: 14
        width: 1
        color: Theme.bg2
    }

    Column {
        id: tabColumn
        anchors.top: parent.top
        anchors.topMargin: 14
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: 6

        Repeater {
            model: root.tabsModel

            delegate: Item {
                id: tabDelegate
                width: tabColumn.width
                height: root.tabButtonHeight

                readonly property bool isActive: root.activeTab === index

                Text {
                    anchors.centerIn: parent
                    text: modelData.icon
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 18
                    color: tabDelegate.isActive || tabMouse.containsMouse ? Theme.fg : Theme.grey

                    Behavior on color {
                        ColorAnimation {
                            duration: 120
                        }
                    }
                }

                MouseArea {
                    id: tabMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.tabSelected(index)
                }
            }
        }
    }

    StretchIndicator {
        id: tabIndicator
        orientation: "vertical"
        thickness: root.barWidth
        compactLength: root.barHeight
        stretchedLength: root.stretchedHeight
        halfDuration: root.halfDuration
        indicatorColor: Theme.fg
        x: 2
    }
}
