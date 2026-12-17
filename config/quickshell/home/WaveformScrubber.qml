import QtQuick
import QtQuick.Layouts
import "../themes"

ColumnLayout {
    id: waveRoot

    property real value: 0
    property real maximumValue: 1
    property bool interactive: true
    property bool active: true
    property int barCount: 58
    property string seedText: ""
    property var peaks: []

    property bool dragging: false
    property real dragValue: 0

    signal seekRequested(real seconds)
    signal dragStateChanged(bool dragging)

    spacing: 6

    readonly property real shownValue: dragging ? dragValue : value
    readonly property real progress: maximumValue > 0
        ? Math.max(0, Math.min(1, shownValue / maximumValue))
        : 0

    function formatDuration(sec) {
        if (isNaN(sec) || sec < 0) return "0:00";
        var total = Math.floor(sec);
        var hrs = Math.floor(total / 3600);
        var mins = Math.floor((total % 3600) / 60);
        var secs = total % 60;
        var padSecs = secs < 10 ? "0" + secs : String(secs);
        if (hrs > 0) {
            var padMins = mins < 10 ? "0" + mins : String(mins);
            return hrs + ":" + padMins + ":" + padSecs;
        }
        return mins + ":" + padSecs;
    }

    function seedBase(seed) {
        var h = 2166136261;
        var s = seed || "default";
        for (var i = 0; i < s.length; i++) {
            h ^= s.charCodeAt(i);
            h = (h * 16777619) >>> 0;
        }
        return h >>> 0;
    }

    function barNoise(idx, baseSeed) {
        var x = (baseSeed ^ Math.imul(idx + 1, 0x9e3779b1)) >>> 0;
        x ^= x >>> 16;
        x = Math.imul(x, 0x85ebca6b) >>> 0;
        x ^= x >>> 13;
        x = Math.imul(x, 0xc2b2ae35) >>> 0;
        x ^= x >>> 16;
        return (x >>> 0) / 4294967295;
    }

    function peakAt(idx) {
        if (!peaks || peaks.length === 0) return -1;
        var mapped = Math.min(peaks.length - 1, Math.floor((idx / Math.max(1, barCount)) * peaks.length));
        return peaks[mapped] || 0;
    }

    function barRatio(idx) {
        var realPeak = peakAt(idx);
        if (realPeak >= 0) {
            return Math.max(0.10, Math.min(1.0, 0.08 + 0.92 * realPeak));
        }

        var norm = barCount > 1 ? idx / (barCount - 1) : 0.5;
        var envelope = Math.pow(Math.sin(norm * Math.PI), 0.65);
        var baseSeed = seedBase(seedText);
        var n0 = barNoise(idx, baseSeed);
        var nPrev = barNoise(Math.max(0, idx - 1), baseSeed);
        var nNext = barNoise(Math.min(barCount - 1, idx + 1), baseSeed);
        var localEnergy = 0.65 * n0 + 0.175 * nPrev + 0.175 * nNext;
        var shaped = 0.22 + 0.78 * Math.pow(localEnergy, 0.85);
        return Math.max(0.12, Math.min(1.0, envelope * shaped));
    }

    function xToSeconds(xPos) {
        if (waveArea.width <= 0 || maximumValue <= 0) return 0;
        var ratio = Math.max(0, Math.min(1, xPos / waveArea.width));
        return ratio * maximumValue;
    }

    Item {
        id: waveArea
        Layout.fillWidth: true
        Layout.preferredHeight: 34

        Row {
            id: barsRow
            anchors.fill: parent
            spacing: 0

            Repeater {
                model: waveRoot.barCount

                Item {
                    required property int index
                    readonly property real slotWidth: barsRow.width > 0 ? (barsRow.width / waveRoot.barCount) : 0
                    readonly property real barW: Math.max(2, Math.min(3, slotWidth * 0.48))
                    readonly property real ratio: waveRoot.barRatio(index)
                    readonly property real barFrac: (index + 0.5) / waveRoot.barCount
                    readonly property bool isPlayed: barFrac <= waveRoot.progress

                    width: slotWidth
                    height: barsRow.height

                    Rectangle {
                        anchors.centerIn: parent
                        width: barW
                        height: Math.max(4, Math.round(barsRow.height * ratio))
                        radius: width / 2
                        color: {
                            if (isPlayed) {
                                return waveRoot.active ? Theme.accent : Qt.darker(Theme.accent, 1.25);
                            }
                            return Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.24);
                        }

                        Behavior on color {
                            ColorAnimation { duration: 80 }
                        }
                    }
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            enabled: waveRoot.interactive && waveRoot.maximumValue > 0
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            preventStealing: true

            onPressed: function(mouse) {
                waveRoot.dragging = true;
                waveRoot.dragValue = waveRoot.xToSeconds(mouse.x);
                waveRoot.dragStateChanged(true);
            }

            onPositionChanged: function(mouse) {
                if (pressed) {
                    waveRoot.dragValue = waveRoot.xToSeconds(mouse.x);
                }
            }

            onReleased: function(mouse) {
                var target = waveRoot.xToSeconds(mouse.x);
                waveRoot.dragValue = target;
                waveRoot.dragging = false;
                waveRoot.dragStateChanged(false);
                waveRoot.seekRequested(target);
            }

            onCanceled: {
                waveRoot.dragging = false;
                waveRoot.dragStateChanged(false);
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true

        Text {
            text: waveRoot.formatDuration(waveRoot.shownValue)
            font.family: "JetBrainsMono Nerd Font Propo"
            font.pixelSize: 11
            color: Theme.grey
        }

        Item { Layout.fillWidth: true }

        Text {
            readonly property real remaining: Math.max(0, waveRoot.maximumValue - waveRoot.shownValue)
            text: waveRoot.maximumValue > 0
                ? "-" + waveRoot.formatDuration(remaining)
                : "-0:00"
            font.family: "JetBrainsMono Nerd Font Propo"
            font.pixelSize: 11
            color: Theme.grey
        }
    }
}
