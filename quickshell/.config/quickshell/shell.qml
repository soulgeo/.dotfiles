import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Scope {
    // qmllint disable uncreatable-type
    id: root
    property bool settingsOpen: false

    PwObjectTracker {
        objects: [ Pipewire.defaultAudioSink ]
    }

    readonly property var audioSink: Pipewire.defaultAudioSink

    PanelWindow {
        id: barWindow
        anchors.top: true
        anchors.left: true
        anchors.right: true

        implicitHeight: 36
        color: "transparent"

        Rectangle {
            id: barRect
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width
            height: parent.height
            color: "#55121212"

            Rectangle {
                id: logoContainer
                anchors.left: parent.left
                anchors.leftMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                width: 36
                height: 24
                color: "transparent"
                radius: 12

                Text {
                    id: logo
                    anchors.centerIn: parent
                    text: ""
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 18
                    color: "#DF6464"
                }
            }

            Item {
                id: wsContainer
                anchors.left: logoContainer.right
                anchors.leftMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                width: wsRow.width
                height: wsRow.height

                readonly property int wsWidth: 30
                readonly property int wsSpacing: 5
                readonly property int dotWidth: 8
                readonly property int dotHeight: 3
                readonly property int stretchedWidth: 26
                readonly property int halfDuration: 80

                // Index 0..4 for workspaces 1..5, or -1 if outside 1..5
                readonly property int activeIndex: {
                    const id = Hyprland.focusedWorkspace?.id ?? -1;
                    return (id >= 1 && id <= wsRepeater.count) ? (id - 1) : -1;
                }

                function dotXForIndex(idx) {
                    const center = wsRow.x + idx * (wsWidth + wsSpacing) + wsWidth / 2;
                    return center - dotWidth / 2;
                }

                onActiveIndexChanged: {
                    if (activeIndex < 0) return;

                    const targetX = dotXForIndex(activeIndex);

                    // Snap immediately on initial load before indicator is visible
                    if (!activeIndicator.visible) {
                        activeIndicator.x = targetX;
                        activeIndicator.width = dotWidth;
                        activeIndicator.visible = true;
                        return;
                    }

                    if (Math.abs(targetX - activeIndicator.x) < 0.5 && activeIndicator.width === dotWidth) {
                        return;
                    }

                    moveAnim.stop();

                    const startX = activeIndicator.x;
                    const delta = stretchedWidth - dotWidth;
                    const travel = targetX - startX;

                    widthFirstHalf.from = activeIndicator.width;
                    widthFirstHalf.to = stretchedWidth;
                    widthSecondHalf.from = stretchedWidth;
                    widthSecondHalf.to = dotWidth;

                    if (targetX > startX) {
                        // Moving right: glide partway while expanding width, then finish moving as width contracts
                        const midX = startX + travel * 0.45;
                        xFirstHalf.from = startX;
                        xFirstHalf.to = midX;

                        xSecondHalf.from = midX;
                        xSecondHalf.to = targetX;
                    } else {
                        // Moving left: shift left by both the stretch delta and part of the travel during expansion,
                        // then settle into targetX while contracting back to dotSize
                        const midX = startX - delta + travel * 0.45;
                        xFirstHalf.from = startX;
                        xFirstHalf.to = midX;

                        xSecondHalf.from = midX;
                        xSecondHalf.to = targetX;
                    }

                    moveAnim.start();
                }

                Rectangle {
                    id: wsBackground
                    width: parent.width
                    height: parent.height
                    anchors.centerIn: parent
                    color: "transparent"
                }

                Row {
                    id: wsRow
                    spacing: wsContainer.wsSpacing
                    anchors.horizontalCenter: parent.horizontalCenter

                    Repeater {
                        id: wsRepeater
                        model: 5

                        // Replace these strings with your actual Nerd Font glyphs (e.g. from nerdfonts.com)
                        readonly property var wsIcons: ["", "", "", "", ""]

                        Rectangle {
                            required property int index

                            property var ws: Hyprland.workspaces.values.find(w => w.id === index + 1) ?? null
                            property bool isActive: wsContainer.activeIndex === index

                            width: wsContainer.wsWidth
                            height: 40
                            color: "transparent"

                            Text {
                                id: iconText
                                anchors.centerIn: parent
                                text: wsRepeater.wsIcons[parent.index] ?? (parent.index + 1)
                                font.family: "JetBrainsMono Nerd Font Propo"
                                font.pixelSize: 12
                                color: parent.ws ? "#EEEEEE" : "#808080"

                                Behavior on color {
                                    ColorAnimation {
                                        duration: 100
                                    }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    Hyprland.dispatch(`hl.dsp.focus({ workspace = ${parent.index + 1} })`);
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    id: activeIndicator
                    visible: false
                    y: wsRow.height - height - 4
                    width: wsContainer.dotWidth
                    height: wsContainer.dotHeight
                    radius: height / 2
                    color: "#EEEEEE"
                }

                ParallelAnimation {
                    id: moveAnim

                    SequentialAnimation {
                        NumberAnimation {
                            id: xFirstHalf
                            target: activeIndicator
                            property: "x"
                            duration: wsContainer.halfDuration
                            easing.type: Easing.InQuad
                        }
                        NumberAnimation {
                            id: xSecondHalf
                            target: activeIndicator
                            property: "x"
                            duration: wsContainer.halfDuration
                            easing.type: Easing.OutQuad
                        }
                    }

                    SequentialAnimation {
                        NumberAnimation {
                            id: widthFirstHalf
                            target: activeIndicator
                            property: "width"
                            duration: wsContainer.halfDuration
                            easing.type: Easing.InQuad
                        }
                        NumberAnimation {
                            id: widthSecondHalf
                            target: activeIndicator
                            property: "width"
                            duration: wsContainer.halfDuration
                            easing.type: Easing.OutQuad
                        }
                    }
                }
            }

            SystemClock {
                id: clock
                precision: SystemClock.Minutes
            }

            Text {
                anchors.centerIn: parent
                font.family: "JetBrainsMono Nerd Font Propo"
                font.pixelSize: 13
                color: "#EEEEEE"
                text: Qt.formatDateTime(clock.date, " hh:mm AP")
            }

            Row {
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                spacing: 14

                Rectangle {
                    id: trayContainer
                    anchors.verticalCenter: parent.verticalCenter
                    height: 26
                    radius: 13
                    color: isExpanded ? "#1E1E1E" : "transparent"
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
                            color: SystemTray.items.values.length > 0 ? "#EEEEEE" : "#808080"
                            text: trayContainer.isExpanded ? "" : ""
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
                                        trayContainer.menuOpen = visible;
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

                Rectangle {
                    id: settingsContainer
                    anchors.verticalCenter: parent.verticalCenter
                    width: 20
                    height: 26
                    color: "transparent"

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        color: "#EEEEEE"

                        text: ""
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 18
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.settingsOpen = !root.settingsOpen
                    }
                }

                Rectangle {
                    id: powerContainer
                    anchors.verticalCenter: parent.verticalCenter
                    width: 20
                    height: 26
                    color: "transparent"

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        color: "#DF6464"

                        text: "󰐥"
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 18
                    }
                }
            }
        }
    }

    PanelWindow {
        id: settingsOverlay

        // Track whether the close animation is actively playing
        property bool closingAnimActive: false

        visible: root.settingsOpen || closingAnimActive

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.settingsOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        color: "transparent"

        // When settingsOpen becomes false, start the slide-out animation and keep window alive until done
        onVisibleChanged: {
            if (visible && !root.settingsOpen) {
                cardTransform.x = settingsCard.width
            }
        }

        // Backdrop: only active while open so it never blocks desktop clicks when closed
        MouseArea {
            anchors.fill: parent
            enabled: root.settingsOpen
            onClicked: root.settingsOpen = false
        }

        Item {
            id: clipBox
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.topMargin: 46
            anchors.rightMargin: 10
            width: 300
            height: 380

            Rectangle {
                id: settingsCard
                width: 300
                height: 380
                x: 0
                y: 0

                color: "#121212"
                opacity: 1.0

                focus: root.settingsOpen
                Keys.onEscapePressed: (event) => {
                    root.settingsOpen = false
                    event.accepted = true
                }

                transform: Translate {
                    id: cardTransform
                    // Explicitly start offscreen right (300) when closed, 0 when open
                    x: root.settingsOpen ? 0 : settingsCard.width

                    Behavior on x {
                        NumberAnimation {
                            id: slideAnim
                            duration: 220
                            easing.type: Easing.OutCubic
                            onRunningChanged: {
                                settingsOverlay.closingAnimActive = running && !root.settingsOpen
                            }
                        }
                    }
                }

                // Absorb clicks inside the card so they don't trigger backdrop close
                MouseArea {
                    anchors.fill: parent
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 20
                    spacing: 16

                    // Volume Section
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true

                            // Clickable mute toggle icon/label
                            Text {
                                readonly property bool muted: root.audioSink?.audio?.muted ?? false
                                text: muted ? "󰝟  Volume (Muted)" : "󰕾  Volume"
                                color: muted ? "#f87171" : "#e4e4e7"
                                font.family: "JetBrainsMono Nerd Font Propo"
                                font.pixelSize: 13
                                font.weight: Font.Medium

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (root.audioSink?.audio) {
                                            root.audioSink.audio.muted = !root.audioSink.audio.muted
                                        }
                                    }
                                }
                            }
                            Item { Layout.fillWidth: true }

                            // Live percentage readout
                            Text {
                                readonly property real vol: root.audioSink?.audio?.volume ?? 0
                                text: Math.round(vol * 100) + "%"
                                color: "#a1a1aa"
                                font.family: "JetBrainsMono Nerd Font Propo"
                                font.pixelSize: 12
                            }
                        }

                        // Custom styled volume slider
                        Slider {
                            id: volumeSlider
                            Layout.fillWidth: true
                            from: 0.0
                            to: 1.0
                            stepSize: 0.01

                            // Sync from PipeWire when not actively dragging
                            value: root.audioSink?.audio?.volume ?? 0

                            onMoved: {
                                if (root.audioSink?.audio) {
                                    root.audioSink.audio.volume = value
                                    if (root.audioSink.audio.muted && value > 0) {
                                        root.audioSink.audio.muted = false
                                    }
                                }
                            }

                            background: Rectangle {
                                x: volumeSlider.leftPadding
                                y: volumeSlider.topPadding + volumeSlider.availableHeight / 2 - height / 2
                                implicitWidth: 200
                                implicitHeight: 6
                                width: volumeSlider.availableWidth
                                height: implicitHeight
                                radius: 3
                                color: "#27272a"

                                Rectangle {
                                    width: volumeSlider.visualPosition * parent.width
                                    height: parent.height
                                    radius: 3
                                    color: (root.audioSink?.audio?.muted ?? false) ? "#71717a" : "#89b4fa"
                                }
                            }

                            handle: Rectangle {
                                x: volumeSlider.leftPadding + volumeSlider.visualPosition * (volumeSlider.availableWidth - width)
                                y: volumeSlider.topPadding + volumeSlider.availableHeight / 2 - height / 2
                                implicitWidth: 16
                                implicitHeight: 16
                                radius: 8
                                color: volumeSlider.pressed ? "#b4befe" : "#cdd6f4"
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }
                }
            }
        }
    }
}
