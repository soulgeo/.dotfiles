import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import "../components"
import "../themes"

ColumnLayout {
    id: root
    spacing: (root.expanded || dropdownContainer.height > 0) ? 8 : 0

    Behavior on spacing {
        NumberAnimation {
            duration: 180
            easing.type: Easing.OutCubic
        }
    }

    property bool expanded: false
    property int hoveredIndex: -1

    readonly property int barWidth: 3
    readonly property int barHeight: 14
    readonly property int stretchedHeight: 26
    readonly property int halfDuration: 80
    readonly property int rowHeight: 30
    readonly property int rowSpacing: 2
    readonly property int listPadding: 4
    readonly property int maxVisibleHeight: 180

    PwObjectTracker {
        objects: Pipewire.nodes.values
    }

    readonly property var audioSinks: {
        const nodes = Pipewire.nodes.values || [];
        return nodes.filter(node => {
            if (!node || !node.isSink || node.isStream) return false;
            const mediaClass = node.properties ? node.properties["media.class"] : undefined;
            if (mediaClass && mediaClass !== "Audio/Sink") return false;
            return true;
        });
    }

    function indicatorYForIndex(idx) {
        const item = sinkRepeater.itemAt(idx);
        if (!item) return 0;
        const rowCenterY = sinkColumn.y + item.y + item.height / 2;
        return rowCenterY - root.barHeight / 2;
    }

    onAudioSinksChanged: {
        if (hoveredIndex >= audioSinks.length) {
            hoveredIndex = -1;
        }
    }

    onExpandedChanged: {
        if (!expanded) {
            hoveredIndex = -1;
            hoverIndicator.visible = false;
        }
    }

    onHoveredIndexChanged: {
        if (!expanded || hoveredIndex < 0 || hoveredIndex >= audioSinks.length) {
            hoverIndicator.visible = false;
            return;
        }
        hoverIndicator.x = 8;
        hoverIndicator.moveTo(indicatorYForIndex(hoveredIndex));
    }

    Item {
        id: triggerRow
        Layout.fillWidth: true
        Layout.preferredHeight: 24

        RowLayout {
            anchors.fill: parent
            spacing: 6

            Text {
                text: "Switch Audio Output"
                color: (triggerMouse.containsMouse || root.expanded) ? Theme.fg : Theme.grey
                font.family: "JetBrainsMono Nerd Font Propo"
                font.pixelSize: 12
                font.weight: Font.Medium
                verticalAlignment: Text.AlignVCenter

                Behavior on color {
                    ColorAnimation {
                        duration: 120
                    }
                }
            }

            Text {
                text: ""
                color: (triggerMouse.containsMouse || root.expanded) ? Theme.fg : Theme.grey
                font.family: "JetBrainsMono Nerd Font Propo"
                font.pixelSize: 12
                verticalAlignment: Text.AlignVCenter
                rotation: root.expanded ? 180 : 0

                Behavior on rotation {
                    NumberAnimation {
                        duration: 160
                        easing.type: Easing.OutCubic
                    }
                }

                Behavior on color {
                    ColorAnimation {
                        duration: 120
                    }
                }
            }

            Item { Layout.fillWidth: true }
        }

        MouseArea {
            id: triggerMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.expanded = !root.expanded
        }
    }

    Rectangle {
        id: dropdownContainer

        readonly property int contentTotalHeight: root.audioSinks.length > 0
            ? (root.audioSinks.length * root.rowHeight + Math.max(0, root.audioSinks.length - 1) * root.rowSpacing + root.listPadding * 2)
            : (root.rowHeight + root.listPadding * 2)
        readonly property int targetHeight: Math.min(root.maxVisibleHeight, contentTotalHeight)

        Layout.fillWidth: true
        Layout.preferredHeight: root.expanded ? targetHeight : 0
        visible: root.expanded || height > 0
        opacity: root.expanded ? 1.0 : 0.0
        clip: true

        color: Theme.bg2
        border.color: Theme.accent_dim
        border.width: 1
        radius: 0

        Behavior on Layout.preferredHeight {
            NumberAnimation {
                duration: 180
                easing.type: Easing.OutCubic
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: 150
                easing.type: Easing.OutCubic
            }
        }

        Flickable {
            id: sinkFlickable
            anchors.fill: parent
            anchors.margins: root.listPadding
            contentWidth: width
            contentHeight: listContent.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            HoverHandler {
                id: listHover
                onHoveredChanged: {
                    if (!hovered) {
                        root.hoveredIndex = -1;
                    }
                }
            }

            Item {
                id: listContent
                width: sinkFlickable.width
                height: sinkColumn.implicitHeight

                Column {
                    id: sinkColumn
                    width: parent.width
                    spacing: root.rowSpacing

                    Repeater {
                        id: sinkRepeater
                        model: root.audioSinks

                        Rectangle {
                            id: sinkRow
                            required property var modelData
                            required property int index

                            width: sinkColumn.width
                            height: root.rowHeight
                            color: "transparent"

                            readonly property bool isDefault: (Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.id : -1) === modelData.id
                            readonly property bool isHovered: root.hoveredIndex === index

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                spacing: 8

                                // Spacer preserving alignment where the StretchIndicator sits
                                Item {
                                    Layout.preferredWidth: root.barWidth
                                    Layout.preferredHeight: root.barHeight
                                }

                                Text {
                                    text: sinkRow.modelData.description || sinkRow.modelData.nickname || sinkRow.modelData.name || "Unknown Output"
                                    font.family: "JetBrainsMono Nerd Font Propo"
                                    font.pixelSize: 12
                                    font.weight: sinkRow.isDefault ? Font.DemiBold : Font.Normal
                                    color: sinkRow.isDefault ? Theme.accent : (sinkRow.isHovered ? Theme.fg : Theme.grey)
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                    verticalAlignment: Text.AlignVCenter

                                    Behavior on color {
                                        ColorAnimation {
                                            duration: 120
                                        }
                                    }
                                }

                                Text {
                                    text: "󰄬"
                                    font.family: "JetBrainsMono Nerd Font Propo"
                                    font.pixelSize: 12
                                    color: Theme.accent
                                    visible: sinkRow.isDefault
                                    verticalAlignment: Text.AlignVCenter
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: root.hoveredIndex = sinkRow.index
                                onClicked: {
                                    Pipewire.preferredDefaultAudioSink = sinkRow.modelData;
                                    root.expanded = false;
                                }
                            }
                        }
                    }
                }

                StretchIndicator {
                    id: hoverIndicator
                    orientation: "vertical"
                    thickness: root.barWidth
                    compactLength: root.barHeight
                    stretchedLength: root.stretchedHeight
                    halfDuration: root.halfDuration
                    indicatorColor: Theme.fg
                    x: 8
                }
            }
        }

        Text {
            anchors.centerIn: parent
            visible: root.audioSinks.length === 0
            text: "No output devices"
            color: Theme.grey
            font.family: "JetBrainsMono Nerd Font Propo"
            font.pixelSize: 12
        }
    }
}
