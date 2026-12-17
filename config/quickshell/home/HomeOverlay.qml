import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../common"
import "../components"
import "../themes"

BaseOverlay {
    id: root

    required property var mprisService

    cardWidth: 620
    cardHeight: 332
    alignment: "top-center"

    property real displayPosition: 0
    property bool waveformDragging: false
    property real mpdVolume: 0.5
    property bool volumeDragging: false

    readonly property real trackLength: (root.mprisService && root.mprisService.length > 0)
        ? root.mprisService.length
        : 1

    readonly property bool hasServiceVolume: root.mprisService !== null
        && root.mprisService.mpdVolume !== undefined

    function formatDuration(sec: real): string {
        if (isNaN(sec) || sec < 0) return "0:00";
        const total = Math.floor(sec);
        const hrs = Math.floor(total / 3600);
        const mins = Math.floor((total % 3600) / 60);
        const secs = total % 60;
        const padSecs = secs < 10 ? "0" + secs : String(secs);
        if (hrs > 0) {
            const padMins = mins < 10 ? "0" + mins : String(mins);
            return `${hrs}:${padMins}:${padSecs}`;
        }
        return `${mins}:${padSecs}`;
    }

    function syncPosition(): void {
        if (mprisService && !root.waveformDragging) {
            root.displayPosition = mprisService.position;
        }
    }

    function syncMpdVolume(): void {
        if (root.volumeDragging) return;
        if (root.hasServiceVolume) {
            root.mpdVolume = Math.max(0, Math.min(1, Number(root.mprisService.mpdVolume)));
        } else if (!mpcGetVolumeProc.running) {
            mpcGetVolumeProc.running = true;
        }
    }

    function applyMpdVolume(vol: real): void {
        const clamped = Math.max(0, Math.min(1, vol));
        const pct = Math.round(clamped * 100);
        root.mpdVolume = clamped;

        if (root.mprisService && typeof root.mprisService.setMpdVolume === "function") {
            root.mprisService.setMpdVolume(clamped);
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

    WeatherService {
        id: weatherService
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Connections {
        target: root.mprisService
        function onActivePlayerChanged(): void {
            root.syncPosition();
            root.syncMpdVolume();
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
        running: root.isOpen && root.mprisService && root.mprisService.isPlaying && !root.waveformDragging
        repeat: true
        onTriggered: root.syncPosition()
    }

    onIsOpenChanged: {
        if (isOpen) {
            weatherService.refreshIfStale();
            syncPosition();
            syncMpdVolume();
        }
    }

    onKeyPressed: (event) => {
        if (event.key === Qt.Key_Q) {
            root.closeRequested();
            event.accepted = true;
        } else if (event.key === Qt.Key_Space && mprisService) {
            mprisService.togglePlaying();
            event.accepted = true;
        } else if (event.key === Qt.Key_N && mprisService) {
            mprisService.next();
            event.accepted = true;
        } else if (event.key === Qt.Key_P && mprisService) {
            mprisService.previous();
            event.accepted = true;
        }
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

    RowLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 20

        // Left Column: Time, Date, Weather
        ColumnLayout {
            Layout.preferredWidth: 240
            Layout.minimumWidth: 240
            Layout.maximumWidth: 240
            Layout.fillWidth: false
            Layout.fillHeight: true
            spacing: 4

            Text {
                id: bigClockText
                text: Qt.formatDateTime(clock.date, "HH:mm")
                font.family: "JetBrainsMono Nerd Font Propo"
                font.pixelSize: 48
                font.weight: Font.Bold
                color: Theme.fg
                Layout.fillWidth: true
            }

            Text {
                id: dateText
                text: Qt.formatDateTime(clock.date, "dddd, MMM d")
                font.family: "JetBrainsMono Nerd Font Propo"
                font.pixelSize: 13
                color: Theme.grey
                Layout.fillWidth: true
                Layout.bottomMargin: 10
            }

            // Weather Box
            Rectangle {
                id: weatherBox
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: Theme.bg2
                border.width: 1
                border.color: weatherHover.hovered
                    ? Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.3)
                    : Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.12)

                Behavior on border.color {
                    ColorAnimation { duration: 120 }
                }

                HoverHandler {
                    id: weatherHover
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: weatherService.refresh()
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 6
                    visible: weatherService.hasData

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Text {
                            text: weatherService.weatherIcon
                            font.family: "JetBrainsMono Nerd Font Propo"
                            font.pixelSize: 30
                            color: Theme.accent
                            Layout.alignment: Qt.AlignVCenter
                        }

                        Text {
                            text: `${weatherService.tempC}°C`
                            font.family: "JetBrainsMono Nerd Font Propo"
                            font.pixelSize: 24
                            font.weight: Font.DemiBold
                            color: Theme.fg
                            Layout.alignment: Qt.AlignVCenter
                        }

                        Item { Layout.fillWidth: true }

                        ColumnLayout {
                            spacing: 1
                            Layout.alignment: Qt.AlignVCenter

                            Text {
                                text: `H:${weatherService.maxTempC}° L:${weatherService.minTempC}°`
                                font.family: "JetBrainsMono Nerd Font Propo"
                                font.pixelSize: 11
                                color: Theme.grey
                                Layout.alignment: Qt.AlignRight
                            }

                            Text {
                                text: `Feels ${weatherService.feelsLikeC}°`
                                font.family: "JetBrainsMono Nerd Font Propo"
                                font.pixelSize: 11
                                color: Theme.grey
                                Layout.alignment: Qt.AlignRight
                            }
                        }
                    }

                    Text {
                        text: weatherService.condition
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 12
                        color: Theme.fg
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    Item { Layout.fillHeight: true }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            text: `󰍎 ${weatherService.locationName}`
                            font.family: "JetBrainsMono Nerd Font Propo"
                            font.pixelSize: 11
                            color: Theme.grey
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }

                        Text {
                            text: `󰖎 ${weatherService.humidity}%  󰖝 ${weatherService.windKmph}km/h`
                            font.family: "JetBrainsMono Nerd Font Propo"
                            font.pixelSize: 11
                            color: Theme.grey
                        }
                    }
                }

                // Loading / Error Fallback inside Weather Box
                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 6
                    visible: !weatherService.hasData

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: weatherService.loading ? "󰖐" : "󰖪"
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 24
                        color: Theme.grey
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: weatherService.loading
                            ? "Loading weather..."
                            : (weatherService.errorText || "Click to load weather")
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 11
                        color: Theme.grey
                    }
                }
            }
        }

        // Vertical Divider
        Rectangle {
            Layout.preferredWidth: 1
            Layout.fillHeight: true
            color: Theme.bg2
        }

        // Right Column: MPD Music Player
        Item {
            Layout.preferredWidth: 0
            Layout.fillWidth: true
            Layout.fillHeight: true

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
                            source: root.mprisService ? root.mprisService.trackArtUrl : ""
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            smooth: true
                            visible: status === Image.Ready
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: albumArt.status !== Image.Ready || !root.mprisService || root.mprisService.trackArtUrl === ""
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
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.openMusicPlayer()
                        }

                        Text {
                            text: (root.mprisService && root.mprisService.trackTitle !== "")
                                ? root.mprisService.trackTitle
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
                            text: (root.mprisService && root.mprisService.trackArtist !== "")
                                ? root.mprisService.trackArtist
                                : ""
                            font.family: "JetBrainsMono Nerd Font Propo"
                            font.pixelSize: 13
                            color: Theme.grey
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }

                        Text {
                            visible: root.mprisService && root.mprisService.trackAlbum !== ""
                            text: root.mprisService ? root.mprisService.trackAlbum : ""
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
                    interactive: root.mprisService !== null
                    active: root.mprisService !== null && root.mprisService.isPlaying
                    seedText: root.mprisService ? root.mprisService.trackTitle : ""

                    onDragStateChanged: (dragging) => {
                        root.waveformDragging = dragging;
                    }

                    onSeekRequested: (seconds) => {
                        if (root.mprisService) {
                            root.mprisService.seekTo(seconds);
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
                        enabled: root.mprisService !== null
                        onClicked: root.mprisService.previous()
                    }

                    TransportButton {
                        icon: (root.mprisService && root.mprisService.isPlaying) ? "󰏤" : "󰐊"
                        primary: true
                        enabled: root.mprisService !== null
                        onClicked: root.mprisService.togglePlaying()
                    }

                    TransportButton {
                        icon: "󰒭"
                        enabled: root.mprisService !== null
                        onClicked: root.mprisService.next()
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
    }
}
