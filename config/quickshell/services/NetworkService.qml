import QtQuick
import Quickshell.Io
import "network/helpers.js" as NetHelpers
import "network/iwd.js" as IwdParser
import "network/nm.js" as NmParser

Item {
    id: root
    visible: false

    property bool active: false

    // Backend: "unknown" | "nm" | "iwd" | "networkctl"
    property string backend: "unknown"
    property bool refreshing: false
    property bool scanning: false
    property string connectingSsid: ""
    property string actionError: ""
    property bool _hasIwctl: false

    // Overall status
    property bool wifiAvailable: false
    property bool wifiEnabled: false
    property string wifiDevice: ""
    property bool wiredAvailable: false
    property bool wiredConnected: false
    property string wiredDevice: ""
    property bool isOnline: false
    property bool internetEnabled: false

    // Active connection summary for tiles and info card
    property string connectionType: "none" // "wifi" | "ethernet" | "none"
    property string primaryLabel: "Disconnected"
    property string statusLabel: "Disconnected"

    // Detailed info object for the Internet menu
    property var activeConnection: ({
        type: "none",
        interfaceName: "",
        name: "Not Connected",
        status: "Disconnected",
        ipAddress: "—",
        ipv6Address: "",
        gateway: "—",
        dns: "—",
        macAddress: "—",
        linkSpeed: "—",
        driver: "—",
        vendorModel: "",
        frequency: "",
        security: "",
        signal: 0,
        rssi: 0
    })

    // Array of { ssid, security, secured, signal, rssi, connected, known }
    property var wifiNetworks: []

    property var _speedsMap: ({})
    property var _knownSsids: ({})
    property string _iwDeviceOutput: ""
    property string _iwStationOutput: ""
    property string _iwNetworksOutput: ""
    property string _iwKnownOutput: ""
    property string _networkctlJson: ""
    property var _pendingAction: null

    function _applyState(state): void {
        root._knownSsids = state.knownSsids;
        root.wifiAvailable = state.wifiAvailable;
        root.wifiDevice = state.wifiDevice;
        root.wifiEnabled = state.wifiEnabled;
        root.wifiNetworks = state.wifiNetworks;
        root.wiredAvailable = state.wiredAvailable;
        root.wiredDevice = state.wiredDevice;
        root.wiredConnected = state.wiredConnected;
        root.connectionType = state.connectionType;
        root.isOnline = state.isOnline;
        root.internetEnabled = state.internetEnabled;
        root.primaryLabel = state.primaryLabel;
        root.statusLabel = state.statusLabel;
        root.activeConnection = state.activeConnection;
        root.refreshing = false;
    }

    function _finalizeIwd(iwDev): void {
        _applyState(IwdParser.buildState({
            iwDev: iwDev,
            iwdActive: root.backend === "iwd" && root._hasIwctl,
            networkctlJson: root._networkctlJson,
            speedsMap: root._speedsMap,
            knownOutput: root._iwKnownOutput,
            stationOutput: root._iwStationOutput,
            networksOutput: root._iwNetworksOutput
        }));
    }

    function refresh(): void {
        if (refreshing) return;
        refreshing = true;
        backendDetectProc.running = true;
    }

    function toggleInternet(): void {
        actionError = "";
        if (wifiAvailable && (!wiredConnected || connectionType === "wifi" || !wifiEnabled)) {
            setWifiEnabled(!wifiEnabled);
            return;
        }
        if (backend === "nm") {
            const target = internetEnabled ? "off" : "on";
            runAction(["nmcli", "networking", target], "Failed to toggle networking");
            return;
        }
        if (wiredDevice !== "") {
            const cmd = internetEnabled ? "down" : "up";
            runAction(["networkctl", cmd, wiredDevice], "Permission required to toggle wired link");
        }
    }

    function setWifiEnabled(enabled: bool): void {
        actionError = "";
        if (!wifiAvailable) return;
        if (backend === "nm") {
            runAction(["nmcli", "radio", "wifi", enabled ? "on" : "off"], "Failed to toggle Wi-Fi");
            return;
        }
        if (backend === "iwd" && _hasIwctl && wifiDevice !== "") {
            runAction(
                ["iwctl", "device", wifiDevice, "set-property", "Powered", enabled ? "on" : "off"],
                "Failed to toggle Wi-Fi"
            );
        } else {
            actionError = "Wi-Fi backend (iwd) is not available";
        }
    }

    function scanWifi(): void {
        if (!wifiAvailable || !wifiEnabled || scanning) return;
        actionError = "";
        if (backend === "nm") {
            scanning = true;
            scanProc.command = ["nmcli", "device", "wifi", "rescan"];
            scanProc.running = true;
        } else if (backend === "iwd" && _hasIwctl && wifiDevice !== "") {
            scanning = true;
            scanProc.command = ["iwctl", "station", wifiDevice, "scan"];
            scanProc.running = true;
        } else {
            actionError = "Wi-Fi backend (iwd) is not available";
        }
    }

    function connectWifi(ssid: string, passphrase: string, security: string): void {
        if (!ssid || connectingSsid !== "") return;
        actionError = "";

        if (backend === "nm") {
            connectingSsid = ssid;
            if (passphrase && passphrase.length > 0) {
                connectProc.command = ["nmcli", "device", "wifi", "connect", ssid, "password", passphrase];
            } else {
                connectProc.command = ["nmcli", "device", "wifi", "connect", ssid];
            }
            connectProc.running = true;
        } else if (backend === "iwd" && _hasIwctl && wifiDevice !== "") {
            connectingSsid = ssid;
            const dev = wifiDevice;
            if (passphrase && passphrase.length > 0) {
                connectProc.command = ["iwctl", "--dont-ask", "--passphrase", passphrase, "station", dev, "connect", ssid];
            } else {
                connectProc.command = ["iwctl", "--dont-ask", "station", dev, "connect", ssid];
            }
            connectProc.running = true;
        } else {
            actionError = "Wi-Fi backend (iwd) is not available";
        }
    }

    function disconnectWifi(): void {
        if (!wifiAvailable || wifiDevice === "") return;
        actionError = "";
        if (backend === "nm") {
            runAction(["nmcli", "device", "disconnect", wifiDevice], "Failed to disconnect Wi-Fi");
        } else if (backend === "iwd" && _hasIwctl) {
            runAction(["iwctl", "station", wifiDevice, "disconnect"], "Failed to disconnect Wi-Fi");
        } else {
            actionError = "Wi-Fi backend (iwd) is not available";
        }
    }

    function forgetWifi(ssid: string): void {
        if (!ssid) return;
        actionError = "";
        if (backend === "nm") {
            runAction(["nmcli", "connection", "delete", "id", ssid], "Failed to forget network");
        } else if (backend === "iwd" && _hasIwctl) {
            runAction(["iwctl", "known-networks", ssid, "forget"], "Failed to forget network");
        } else {
            actionError = "Wi-Fi backend (iwd) is not available";
        }
    }

    function runAction(cmd: var, fallbackError: string): void {
        if (actionProc.running) {
            _pendingAction = { cmd: cmd, fallbackError: fallbackError };
            return;
        }
        actionProc.fallbackError = fallbackError;
        actionProc.command = cmd;
        actionProc.running = true;
    }

    Timer {
        id: pollTimer
        interval: root.active ? 4000 : 20000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    Timer {
        id: postScanRefreshTimer
        interval: 1200
        repeat: false
        onTriggered: {
            root.scanning = false;
            root.refresh();
        }
    }

    Component.onCompleted: refresh()

    // --- Process: Detect active backend (NetworkManager vs iwd/systemd-networkd) ---
    Process {
        id: backendDetectProc
        command: [
            "sh", "-c",
            "nm_state=$(nmcli -t -f RUNNING general 2>/dev/null || echo none); " +
            "if command -v iwctl >/dev/null 2>&1; then has_iw=1; else has_iw=0; fi; " +
            "printf '%s|%s\\n' \"$nm_state\" \"$has_iw\""
        ]
        property string buf: ""
        stdout: SplitParser { splitMarker: ""; onRead: data => backendDetectProc.buf += data }
        onRunningChanged: { if (running) buf = ""; }
        onExited: {
            const parts = buf.trim().split("|");
            const nmState = (parts[0] || "").toLowerCase();
            const hasIw = parts[1] === "1";

            root._hasIwctl = hasIw;
            if (nmState === "running") {
                root.backend = "nm";
            } else if (hasIw) {
                root.backend = "iwd";
            } else {
                root.backend = "networkctl";
            }
            sysSpeedProc.running = true;
        }
    }

    // --- Process: Read link speeds from sysfs ---
    Process {
        id: sysSpeedProc
        command: ["sh", "-c", "for d in /sys/class/net/*; do n=${d##*/}; s=$(cat \"$d/speed\" 2>/dev/null || echo ''); echo \"$n=$s\"; done"]
        property string buf: ""
        stdout: SplitParser { splitMarker: ""; onRead: data => sysSpeedProc.buf += data }
        onRunningChanged: { if (running) buf = ""; }
        onExited: {
            const map = {};
            const lines = buf.split("\n");
            for (let i = 0; i < lines.length; i++) {
                const line = lines[i].trim();
                const eq = line.indexOf("=");
                if (eq > 0) {
                    const name = line.slice(0, eq);
                    const val = parseInt(line.slice(eq + 1), 10);
                    if (!isNaN(val) && val > 0) {
                        map[name] = val;
                    }
                }
            }
            root._speedsMap = map;
            networkctlProc.running = true;
        }
    }

    // --- Process: Query systemd-networkd JSON for interface details ---
    Process {
        id: networkctlProc
        command: ["networkctl", "list", "--json=short"]
        property string buf: ""
        stdout: SplitParser { splitMarker: ""; onRead: data => networkctlProc.buf += data }
        onRunningChanged: { if (running) buf = ""; }
        onExited: {
            root._networkctlJson = buf;
            if (root.backend === "nm") {
                nmQueryProc.running = true;
            } else if (root.backend === "iwd" && root._hasIwctl) {
                iwDeviceProc.running = true;
            } else {
                root._iwDeviceOutput = "";
                root._iwKnownOutput = "";
                root._iwStationOutput = "";
                root._iwNetworksOutput = "";
                root._finalizeIwd({ available: false, device: "", powered: false, mode: "" });
            }
        }
    }

    // --- iwd Query Chain ---
    Process {
        id: iwDeviceProc
        command: ["iwctl", "device", "list"]
        property string buf: ""
        stdout: SplitParser { splitMarker: ""; onRead: data => iwDeviceProc.buf += data }
        onRunningChanged: { if (running) buf = ""; }
        onExited: {
            root._iwDeviceOutput = buf;
            iwKnownProc.running = true;
        }
    }

    Process {
        id: iwKnownProc
        command: ["iwctl", "known-networks", "list"]
        property string buf: ""
        stdout: SplitParser { splitMarker: ""; onRead: data => iwKnownProc.buf += data }
        onRunningChanged: { if (running) buf = ""; }
        onExited: {
            root._iwKnownOutput = buf;
            const parsedDev = IwdParser.parseDeviceList(root._iwDeviceOutput);
            if (parsedDev.device !== "" && parsedDev.powered) {
                iwStationProc.command = ["iwctl", "station", parsedDev.device, "show"];
                iwStationProc.running = true;
            } else {
                root._iwStationOutput = "";
                root._iwNetworksOutput = "";
                root._finalizeIwd(parsedDev);
            }
        }
    }

    Process {
        id: iwStationProc
        property string buf: ""
        stdout: SplitParser { splitMarker: ""; onRead: data => iwStationProc.buf += data }
        onRunningChanged: { if (running) buf = ""; }
        onExited: {
            root._iwStationOutput = buf;
            const parsedDev = IwdParser.parseDeviceList(root._iwDeviceOutput);
            if (parsedDev.device !== "" && parsedDev.powered) {
                iwNetworksProc.command = ["iwctl", "station", parsedDev.device, "get-networks", "rssi-dbms"];
                iwNetworksProc.running = true;
            } else {
                root._iwNetworksOutput = "";
                root._finalizeIwd(parsedDev);
            }
        }
    }

    Process {
        id: iwNetworksProc
        property string buf: ""
        stdout: SplitParser { splitMarker: ""; onRead: data => iwNetworksProc.buf += data }
        onRunningChanged: { if (running) buf = ""; }
        onExited: {
            root._iwNetworksOutput = buf;
            const parsedDev = IwdParser.parseDeviceList(root._iwDeviceOutput);
            root._finalizeIwd(parsedDev);
        }
    }

    // --- NetworkManager Query Chain ---
    Process {
        id: nmQueryProc
        command: [
            "sh", "-c",
            "nmcli -t -f WIFI,NETWORKING general; echo '===DEV==='; nmcli -t -f DEVICE,TYPE,STATE,CONNECTION device; echo '===CON==='; nmcli -t -f NAME,TYPE connection show; echo '===WIFI==='; nmcli -t -f IN-USE,SSID,SECURITY,SIGNAL,CHAN,RATE device wifi list"
        ]
        property string buf: ""
        stdout: SplitParser { splitMarker: ""; onRead: data => nmQueryProc.buf += data }
        onRunningChanged: { if (running) buf = ""; }
        onExited: {
            root._applyState(NmParser.buildState(buf, root._networkctlJson, root._speedsMap));
        }
    }

    // --- Action Processes ---
    Process {
        id: actionProc
        property string fallbackError: "Action failed"
        property string errBuf: ""
        stderr: SplitParser { splitMarker: ""; onRead: data => actionProc.errBuf += data }
        onRunningChanged: { if (running) errBuf = ""; }
        onExited: (exitCode) => {
            if (exitCode !== 0) {
                const msg = NetHelpers.stripAnsi(errBuf).trim();
                root.actionError = msg !== "" ? msg : fallbackError;
            }
            if (root._pendingAction) {
                const next = root._pendingAction;
                root._pendingAction = null;
                root.runAction(next.cmd, next.fallbackError);
            } else {
                root.refresh();
            }
        }
    }

    Process {
        id: scanProc
        property string errBuf: ""
        stderr: SplitParser { splitMarker: ""; onRead: data => scanProc.errBuf += data }
        onRunningChanged: { if (running) errBuf = ""; }
        onExited: (exitCode) => {
            if (exitCode !== 0) {
                const msg = NetHelpers.stripAnsi(errBuf).trim();
                if (msg !== "") root.actionError = msg;
                root.scanning = false;
                root.refresh();
            } else {
                postScanRefreshTimer.restart();
            }
        }
    }

    Process {
        id: connectProc
        property string errBuf: ""
        property string outBuf: ""
        stdout: SplitParser { splitMarker: ""; onRead: data => connectProc.outBuf += data }
        stderr: SplitParser { splitMarker: ""; onRead: data => connectProc.errBuf += data }
        onRunningChanged: {
            if (running) {
                errBuf = "";
                outBuf = "";
            }
        }
        onExited: (exitCode) => {
            const failedSsid = root.connectingSsid;
            root.connectingSsid = "";
            if (exitCode !== 0) {
                const err = NetHelpers.stripAnsi(errBuf || outBuf).trim();
                root.actionError = err !== "" ? err : `Failed to connect to ${failedSsid}`;
            }
            root.refresh();
        }
    }
}
