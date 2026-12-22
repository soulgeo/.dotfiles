import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../../components"
import "../../themes"

Item {
    id: root

    required property var mpdService
    property bool isOpen: false

    signal closeRequested()

    property real displayPosition: 0
    property bool waveformDragging: false
    property real mpdVolume: 0.5
    property bool volumeDragging: false

    readonly property real trackLength: (root.mpdService && root.mpdService.length > 0)
        ? root.mpdService.length
        : 1

    readonly property bool hasServiceVolume: root.mpdService !== null
        && root.mpdService.mpdVolume !== undefined

    function sync(): void {
        syncPosition();
        syncMpdVolume();
    }

    function syncPosition(): void {
        if (mpdService && !root.waveformDragging) {
            root.displayPosition = mpdService.position;
        }
    }

    function syncMpdVolume(): void {
        if (root.volumeDragging) return;
        if (root.hasServiceVolume) {
            root.mpdVolume = Math.max(0, Math.min(1, Number(root.mpdService.mpdVolume)));
        } else if (!mpcGetVolumeProc.running) {
            mpcGetVolumeProc.running = true;
        }
    }

    function applyMpdVolume(vol: real): void {
        const clamped = Math.max(0, Math.min(1, vol));
        const pct = Math.round(clamped * 100);
        root.mpdVolume = clamped;

        if (root.mpdService && typeof root.mpdService.setMpdVolume === "function") {
            root.mpdService.setMpdVolume(clamped);
        } else {
            mpcSetVolumeProc.command = ["mpc", "volume", String(pct)];
            mpcSetVolumeProc.running = false;
            mpcSetVolumeProc.running = true;
        }
    }

    function openMusicPlayer(): void {
        musicPlayerProc.running = false;
        musicPlayerProc.running = true;
        root.closeRequested();
    }

    Process {
        id: musicPlayerProc
        command: ["sh", "-c", "$HOME/dots/config/hypr/scripts/music-player.sh"]
    }

    Process {
        id: mpcSetVolumeProc
        stderr: SplitParser {
            onRead: (line) => console.warn("mpc volume error:", line)
        }
    }

    Process {
        id: mpcGetVolumeProc
        command: ["sh", "-c", "mpc volume | awk -F'[:%]' '/volume:/ {gsub(/ /, \"\", $2); print $2}'"]
        stdout: SplitParser {
            onRead: (line) => {
                const parsed = parseFloat(line.trim());
                if (!isNaN(parsed) && !root.volumeDragging) {
                    root.mpdVolume = Math.max(0, Math.min(1, parsed / 100));
                }
            }
        }
    }

    Connections {
        target: root.mpdService
        function onActivePlayerChanged(): void {
            root.sync();
        }
        function onPositionChanged(): void {
            root.syncPosition();
        }
        function onTrackTitleChanged(): void {
            root.syncPosition();
        }
    }

    Timer {
        id: positionTimer
        interval: 500
        running: root.isOpen && root.mpdService && root.mpdService.isPlaying && !root.waveformDragging
        repeat: true
        onTriggered: root.syncPosition()
    }

    component TransportButton: Item {
        id: btnRoot
        required property string icon
        property bool enabled: true
        property bool primary: false
        property int buttonSize: primary ? 40 : 34
        property int iconSize: primary ? 18 : 17
        signal clicked()

        Layout.preferredWidth: buttonSize
        Layout.preferredHeight: buttonSize

        Rectangle {
            anchors.fill: parent
            color: {
                if (!btnRoot.enabled) return btnRoot.primary ? Theme.bg2 : "transparent";
                if (btnRoot.primary) {
                    return btnHover.hovered ? Qt.lighter(Theme.accent, 1.15) : Theme.accent;
                }
                return btnHover.hovered ? Theme.bg2 : "transparent";
            }
            border.width: btnRoot.primary ? 0 : (btnHover.hovered && btnRoot.enabled ? 1 : 0)
            border.color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.2)

            Behavior on color {
                ColorAnimation { duration: 120 }
            }

            Text {
                anchors.centerIn: parent
                text: btnRoot.icon
                font.family: "JetBrainsMono Nerd Font Propo"
                font.pixelSize: btnRoot.iconSize
                color: {
                    if (!btnRoot.enabled) return Qt.darker(Theme.grey, 1.3);
                    if (btnRoot.primary) return Theme.bg;
                    return btnHover.hovered ? Theme.fg : Theme.grey;
                }

                Behavior on color {
                    ColorAnimation { duration: 120 }
                }
            }

            HoverHandler {
                id: btnHover
            }

            MouseArea {
                anchors.fill: parent
                enabled: btnRoot.enabled
                cursorShape: btnRoot.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: btnRoot.clicked()
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        // Album Art + Track Metadata
        RowLayout {
            Layout.fillWidth: true
            spacing: 14

            Rectangle {
                id: artContainer
                Layout.preferredWidth: 96
                Layout.preferredHeight: 96
                color: Theme.bg2
                border.width: 1
                border.color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.15)
                clip: true

                Image {
                    id: albumArt
                    anchors.fill: parent
                    anchors.margins: 1
                    source: root.mpdService ? root.mpdService.trackArtUrl : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    smooth: true
                    visible: status === Image.Ready
                }

                Text {
                    anchors.centerIn: parent
                    visible: albumArt.status !== Image.Ready || !root.mpdService || root.mpdService.trackArtUrl === ""
                    text: "󰎈"
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 32
                    color: Theme.grey
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.openMusicPlayer()
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 4

                MouseArea {
                    // anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.openMusicPlayer()
                }

                Text {
                    text: (root.mpdService && root.mpdService.trackTitle !== "")
                        ? root.mpdService.trackTitle
                        : ""
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 17
                    font.weight: Font.DemiBold
                    color: Theme.fg
                    elide: Text.ElideRight
                    maximumLineCount: 2
                    wrapMode: Text.Wrap
                    Layout.fillWidth: true
                }

                Text {
                    text: (root.mpdService && root.mpdService.trackArtist !== "")
                        ? root.mpdService.trackArtist
                        : ""
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 13
                    color: Theme.grey
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                Text {
                    visible: root.mpdService && root.mpdService.trackAlbum !== ""
                    text: root.mpdService ? root.mpdService.trackAlbum : ""
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 11
                    color: Qt.darker(Theme.grey, 1.15)
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }
        }

        // Amberol-Style Tapered Waveform Scrubber + Durations
        WaveformScrubber {
            id: timelineWaveform
            Layout.fillWidth: true
            Layout.topMargin: 4
            value: root.displayPosition
            maximumValue: root.trackLength
            interactive: root.mpdService !== null
            active: root.mpdService !== null && root.mpdService.isPlaying
            seedText: root.mpdService ? root.mpdService.trackTitle : ""
            peaks: root.mpdService ? root.mpdService.trackPeaks : []

            onDragStateChanged: (dragging) => {
                root.waveformDragging = dragging;
            }

            onSeekRequested: (seconds) => {
                if (root.mpdService) {
                    root.mpdService.seekTo(seconds);
                }
            }
        }

        // Playback Transport Controls
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 2
            spacing: 20

            TransportButton {
                icon: "󰒮"
                enabled: root.mpdService !== null
                onClicked: root.mpdService.previous()
            }

            TransportButton {
                icon: (root.mpdService && root.mpdService.isPlaying) ? "󰏤" : "󰐊"
                primary: true
                enabled: root.mpdService !== null
                onClicked: root.mpdService.togglePlaying()
            }

            TransportButton {
                icon: "󰒭"
                enabled: root.mpdService !== null
                onClicked: root.mpdService.next()
            }
        }

        Item { Layout.preferredHeight: 12 }

        // MPD Volume Bar
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            Layout.bottomMargin: 2
            spacing: 8

            Item {
                Layout.preferredWidth: 24
                Layout.preferredHeight: 20

                Text {
                    anchors.centerIn: parent
                    readonly property bool isZero: root.mpdVolume <= 0.001
                    text: isZero ? "󰝟" : "󰕾"
                    color: isZero ? Theme.grey : Theme.fg
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 16
                    font.weight: Font.Medium

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        property real savedVolume: 0.5
                        onClicked: {
                            if (root.mpdVolume > 0.001) {
                                savedVolume = root.mpdVolume;
                                root.applyMpdVolume(0);
                            } else {
                                root.applyMpdVolume(savedVolume > 0.05 ? savedVolume : 0.5);
                            }
                        }
                    }
                }
            }

            StyledSlider {
                id: mpdVolumeSlider
                Layout.preferredWidth: 120
                from: 0.0
                to: 1.0
                stepSize: 0.01
                muted: root.mpdVolume <= 0.001
                value: root.mpdVolume
                trackHeight: 4
                handleWidth: 5
                handleHeight: 16

                onPressedChanged: {
                    root.volumeDragging = pressed;
                    if (!pressed) {
                        root.applyMpdVolume(value);
                    }
                }

                onMoved: {
                    root.mpdVolume = value;
                    root.applyMpdVolume(value);
                }
            }

            Text {
                text: Math.round(root.mpdVolume * 100) + "%"
                color: Theme.grey
                font.family: "JetBrainsMono Nerd Font Propo"
                font.pixelSize: 12
                Layout.preferredWidth: 34
                horizontalAlignment: Text.AlignRight
            }
        }
    }
}
