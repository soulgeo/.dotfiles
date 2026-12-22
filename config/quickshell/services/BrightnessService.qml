import QtQuick
import Quickshell.Io

Item {
    id: root
    visible: false

    property bool active: false
    property int i2cBus: 7
    property int brightness: 50
    property int pendingValue: -1
    property bool initialized: false
    property bool dragging: false

    function clampBrightness(val) {
        return Math.max(0, Math.min(100, Math.round(val)));
    }

    function refresh() {
        if (getProc.running || setProc.running || root.dragging || root.pendingValue !== -1) {
            return;
        }
        getProc.running = true;
    }

    function updatePreview(val) {
        root.brightness = clampBrightness(val);
    }

    function setBrightness(val) {
        const clamped = clampBrightness(val);
        root.brightness = clamped;
        applyBrightness(clamped);
    }

    function applyBrightness(val) {
        const clamped = clampBrightness(val);
        if (setProc.running) {
            root.pendingValue = clamped;
            return;
        }
        setProc.command = [
            "ddcutil",
            "--bus", root.i2cBus.toString(),
            "--noverify",
            "setvcp", "10", clamped.toString()
        ];
        setProc.running = true;
    }

    Timer {
        id: pollTimer
        interval: root.active ? 5000 : 20000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    Component.onCompleted: refresh()

    Process {
        id: getProc
        command: ["ddcutil", "--bus", root.i2cBus.toString(), "--terse", "getvcp", "10"]

        stdout: SplitParser {
            onRead: data => {
                const parts = data.trim().split(/\s+/);
                if (parts.length >= 4 && !root.dragging && !setProc.running && root.pendingValue === -1) {
                    const val = parseInt(parts[3], 10);
                    if (!isNaN(val)) {
                        root.brightness = root.clampBrightness(val);
                        root.initialized = true;
                    }
                }
            }
        }
    }

    Process {
        id: setProc
        onExited: {
            if (root.pendingValue !== -1) {
                const next = root.pendingValue;
                root.pendingValue = -1;
                root.applyBrightness(next);
            }
        }
    }
}
