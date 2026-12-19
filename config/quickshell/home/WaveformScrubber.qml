import QtQuick
import QtQuick.Layouts
import "../themes"

ColumnLayout {
    id: waveRoot

    property real value: 0
    property real maximumValue: 1
    property bool interactive: true
    property bool active: true
    property int barCount: 64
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

    function peakAt(idx) {
        if (!peaks || peaks.length === 0) return -1;
        if (barCount <= 1) {
            var v = Number(peaks[0]);
            return isNaN(v) ? 0 : Math.max(0, Math.min(1, v));
        }

        var pos = (idx / (barCount - 1)) * (peaks.length - 1);
        var i0 = Math.floor(pos);
        var i1 = Math.min(peaks.length - 1, i0 + 1);
        var frac = pos - i0;

        var v0 = Number(peaks[i0]);
        var v1 = Number(peaks[i1]);
        if (isNaN(v0)) v0 = 0;
        if (isNaN(v1)) v1 = v0;

        return Math.max(0, Math.min(1, v0 + (v1 - v0) * frac));
    }

    function barRatio(idx) {
        var realPeak = peakAt(idx);
        if (realPeak < 0) return 0;
        return Math.max(0, Math.min(1, realPeak));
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
                    readonly property int peaksRevision: waveRoot.peaks ? waveRoot.peaks.length : 0
                    readonly property real slotWidth: barsRow.width > 0 ? (barsRow.width / waveRoot.barCount) : 0
                    readonly property real barW: Math.max(1.5, Math.min(2.5, slotWidth * 0.72))
                    readonly property real ratio: {
                        void(peaksRevision);
                        return waveRoot.barRatio(index);
                    }
                    readonly property real barFrac: (index + 0.5) / waveRoot.barCount
                    readonly property bool isPlayed: barFrac <= waveRoot.progress

                    width: slotWidth
                    height: barsRow.height

                    Rectangle {
                        anchors.centerIn: parent
                        width: barW
                        height: ratio > 0 ? Math.max(1, Math.round(barsRow.height * ratio)) : 0
                        visible: height > 0
                        radius: width / 2
                        color: {
                            if (isPlayed) {
                                return waveRoot.active ? Theme.accent : Qt.darker(Theme.accent, 1.25);
                            }
                            return Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.18);
                        }

                        Behavior on color {
                            ColorAnimation { duration: 60 }
                        }
                    }
                }
            }
        }

        Rectangle {
            visible: waveRoot.maximumValue > 0
            x: Math.max(0, Math.min(waveArea.width - width, waveArea.width * waveRoot.progress - width / 2))
            y: 2
            width: 2
            height: waveArea.height - 4
            radius: 1
            color: Theme.fg
            opacity: waveRoot.dragging ? 0.95 : 0.7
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
