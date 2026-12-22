import QtQuick
import Quickshell.Io
import "../../themes"

Item {
    id: root

    property bool active: false
    property color barColor: Theme.accent
    property int barCount: 5
    property int barWidth: 2
    property int barSpacing: 2
    property int maxBarHeight: 12
    property int minBarHeight: 2

    property var levels: [0, 0, 0, 0, 0]
    property real expandProgress: active ? 1.0 : 0.0

    Behavior on expandProgress {
        NumberAnimation {
            duration: 180
            easing.type: Easing.OutCubic
        }
    }

    readonly property int contentWidth: barCount * barWidth + Math.max(0, barCount - 1) * barSpacing

    implicitWidth: Math.round(contentWidth * expandProgress)
    implicitHeight: maxBarHeight
    width: implicitWidth
    height: implicitHeight
    visible: expandProgress > 0.01
    opacity: expandProgress
    clip: true

    onActiveChanged: {
        if (!active) {
            levels = [0, 0, 0, 0, 0];
        }
    }

    Process {
        id: cavaProc
        running: root.active
        command: [
            "sh",
            "-c",
            "exec cava -p /dev/stdin <<'EOF'\n[general]\nbars = 5\nframerate = 30\nautosens = 1\n[output]\nmethod = raw\nraw_target = /dev/stdout\ndata_format = ascii\nascii_max_range = 100\nchannels = mono\nEOF"
        ]

        stdout: SplitParser {
            onRead: data => {
                if (!root.active) return;
                const parts = data.trim().split(";");
                const next = [0, 0, 0, 0, 0];
                for (let i = 0; i < 5 && i < parts.length; i++) {
                    const val = parseInt(parts[i], 10);
                    if (!isNaN(val)) {
                        next[i] = Math.max(0, Math.min(100, val));
                    }
                }
                root.levels = next;
            }
        }
    }

    Row {
        anchors.centerIn: parent
        spacing: root.barSpacing
        height: root.maxBarHeight

        Repeater {
            model: root.barCount

            Item {
                required property int index
                width: root.barWidth
                height: root.maxBarHeight

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: root.barWidth
                    radius: width / 2
                    color: root.barColor
                    height: Math.max(
                        root.minBarHeight,
                        Math.round((root.levels[parent.index] / 100) * root.maxBarHeight)
                    )

                    Behavior on height {
                        NumberAnimation {
                            duration: 55
                            easing.type: Easing.OutQuad
                        }
                    }

                    Behavior on color {
                        ColorAnimation {
                            duration: 120
                        }
                    }
                }
            }
        }
    }
}
