import QtQuick
import Quickshell.Io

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

    property string _speedsRaw: ""
    property var _speedsMap: ({})
    property var _knownSsids: ({})
    property string _iwDeviceOutput: ""
    property string _iwStationOutput: ""
    property string _iwNetworksOutput: ""
    property string _iwKnownOutput: ""
    property string _networkctlJson: ""
    property string _nmGeneralOutput: ""
    property string _nmDevicesOutput: ""
    property string _nmConnectionsOutput: ""
    property string _nmWifiOutput: ""
    property string _nmDeviceShowOutput: ""
    property var _pendingAction: null

    function stripAnsi(str: string): string {
        return (str || "").replace(/\x1b\[[0-9;]*m/g, "");
    }

    function formatSpeed(mbps: int): string {
        if (!mbps || mbps <= 0) return "—";
        if (mbps >= 1000 && mbps % 1000 === 0) {
            return `${mbps / 1000} Gbps`;
        }
        return `${mbps} Mbps`;
    }

    function rssiToPercent(rssi: int): int {
        if (isNaN(rssi)) return 0;
        return Math.max(0, Math.min(100, Math.round(2 * (rssi + 100))));
    }

    function formatFrequency(freqRaw: string): string {
        const mhz = parseInt(freqRaw, 10);
        if (isNaN(mhz) || mhz <= 0) return freqRaw || "";
        if (mhz >= 5925) return `6 GHz (${mhz} MHz)`;
        if (mhz >= 4900) return `5 GHz (${mhz} MHz)`;
        if (mhz >= 2400) return `2.4 GHz (${mhz} MHz)`;
        return `${mhz} MHz`;
    }

    function ipv4PrefixToMask(prefixLen: int): string {
        if (isNaN(prefixLen) || prefixLen < 0 || prefixLen > 32) return "";
        const mask = prefixLen === 0 ? 0 : (~0 << (32 - prefixLen)) >>> 0;
        return [
            (mask >>> 24) & 255,
            (mask >>> 16) & 255,
            (mask >>> 8) & 255,
            mask & 255
        ].join(".");
    }

    function shellQuote(arg: string): string {
        return "'" + String(arg).replace(/'/g, "'\\''") + "'";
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

        stdout: SplitParser {
            splitMarker: ""
            onRead: data => backendDetectProc.buf += data
        }

        onRunningChanged: {
            if (running) buf = "";
        }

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

        stdout: SplitParser {
            splitMarker: ""
            onRead: data => sysSpeedProc.buf += data
        }

        onRunningChanged: {
            if (running) buf = "";
        }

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

        stdout: SplitParser {
            splitMarker: ""
            onRead: data => networkctlProc.buf += data
        }

        onRunningChanged: {
            if (running) buf = "";
        }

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
                root.finalizeIwdState({ available: false, device: "", powered: false, mode: "" });
            }
        }
    }

    // --- iwd Query Chain ---
    Process {
        id: iwDeviceProc
        command: ["iwctl", "device", "list"]
        property string buf: ""

        stdout: SplitParser {
            splitMarker: ""
            onRead: data => iwDeviceProc.buf += data
        }

        onRunningChanged: {
            if (running) buf = "";
        }

        onExited: {
            root._iwDeviceOutput = buf;
            iwKnownProc.running = true;
        }
    }

    Process {
        id: iwKnownProc
        command: ["iwctl", "known-networks", "list"]
        property string buf: ""

        stdout: SplitParser {
            splitMarker: ""
            onRead: data => iwKnownProc.buf += data
        }

        onRunningChanged: {
            if (running) buf = "";
        }

        onExited: {
            root._iwKnownOutput = buf;
            const parsedDev = root.parseIwDeviceList(root._iwDeviceOutput);
            if (parsedDev.device !== "" && parsedDev.powered) {
                iwStationProc.command = ["iwctl", "station", parsedDev.device, "show"];
                iwStationProc.running = true;
            } else {
                root._iwStationOutput = "";
                root._iwNetworksOutput = "";
                root.finalizeIwdState(parsedDev);
            }
        }
    }

    Process {
        id: iwStationProc
        property string buf: ""

        stdout: SplitParser {
            splitMarker: ""
            onRead: data => iwStationProc.buf += data
        }

        onRunningChanged: {
            if (running) buf = "";
        }

        onExited: {
            root._iwStationOutput = buf;
            const parsedDev = root.parseIwDeviceList(root._iwDeviceOutput);
            if (parsedDev.device !== "" && parsedDev.powered) {
                iwNetworksProc.command = ["iwctl", "station", parsedDev.device, "get-networks", "rssi-dbms"];
                iwNetworksProc.running = true;
            } else {
                root._iwNetworksOutput = "";
                root.finalizeIwdState(parsedDev);
            }
        }
    }

    Process {
        id: iwNetworksProc
        property string buf: ""

        stdout: SplitParser {
            splitMarker: ""
            onRead: data => iwNetworksProc.buf += data
        }

        onRunningChanged: {
            if (running) buf = "";
        }

        onExited: {
            root._iwNetworksOutput = buf;
            const parsedDev = root.parseIwDeviceList(root._iwDeviceOutput);
            root.finalizeIwdState(parsedDev);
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

        stdout: SplitParser {
            splitMarker: ""
            onRead: data => nmQueryProc.buf += data
        }

        onRunningChanged: {
            if (running) buf = "";
        }

        onExited: {
            root.finalizeNmState(buf);
        }
    }

    // --- Action Processes ---
    Process {
        id: actionProc
        property string fallbackError: "Action failed"
        property string errBuf: ""

        stderr: SplitParser {
            splitMarker: ""
            onRead: data => actionProc.errBuf += data
        }

        onRunningChanged: {
            if (running) errBuf = "";
        }

        onExited: (exitCode) => {
            if (exitCode !== 0) {
                const msg = root.stripAnsi(errBuf).trim();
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

        stderr: SplitParser {
            splitMarker: ""
            onRead: data => scanProc.errBuf += data
        }

        onRunningChanged: {
            if (running) errBuf = "";
        }

        onExited: (exitCode) => {
            if (exitCode !== 0) {
                const msg = root.stripAnsi(errBuf).trim();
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

        stdout: SplitParser {
            splitMarker: ""
            onRead: data => connectProc.outBuf += data
        }

        stderr: SplitParser {
            splitMarker: ""
            onRead: data => connectProc.errBuf += data
        }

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
                const err = root.stripAnsi(errBuf || outBuf).trim();
                root.actionError = err !== "" ? err : `Failed to connect to ${failedSsid}`;
            }
            root.refresh();
        }
    }

    // --- Parsing Helpers ---
    function parseNetworkctlInterfaces(): var {
        if (!root._networkctlJson || root._networkctlJson.trim() === "") return [];
        try {
            const parsed = JSON.parse(root._networkctlJson);
            return parsed.Interfaces || [];
        } catch (err) {
            return [];
        }
    }

    function extractInterfaceDetails(iface): var {
        if (!iface) return null;
        let ipv4 = "—";
        let ipv6 = "";
        if (iface.Addresses && iface.Addresses.length > 0) {
            for (let i = 0; i < iface.Addresses.length; i++) {
                const addr = iface.Addresses[i];
                if (addr.Family === 2 && ipv4 === "—") {
                    ipv4 = `${addr.AddressString}/${addr.PrefixLength}`;
                } else if (addr.Family === 10 && ipv6 === "" && addr.ScopeString === "global") {
                    ipv6 = `${addr.AddressString}/${addr.PrefixLength}`;
                }
            }
        }

        let gateway = "—";
        if (iface.Routes && iface.Routes.length > 0) {
            for (let i = 0; i < iface.Routes.length; i++) {
                const r = iface.Routes[i];
                if (r.Family === 2 && r.DestinationPrefixLength === 0 && r.GatewayString) {
                    gateway = r.GatewayString;
                    break;
                }
            }
        }

        const dnsList = [];
        if (iface.DNS && iface.DNS.length > 0) {
            for (let i = 0; i < iface.DNS.length; i++) {
                const d = iface.DNS[i].AddressString;
                if (d && dnsList.indexOf(d) === -1) {
                    dnsList.push(d);
                }
            }
        }

        let mac = "—";
        if (iface.HardwareAddress && iface.HardwareAddress.length === 6) {
            mac = iface.HardwareAddress.map(b => b.toString(16).padStart(2, "0")).join(":");
        }

        const speedVal = root._speedsMap[iface.Name] || 0;
        const modelParts = [];
        if (iface.Vendor) modelParts.push(iface.Vendor);
        if (iface.Model) modelParts.push(iface.Model);

        return {
            name: iface.Name || "",
            type: iface.Type || "",
            operationalState: iface.OperationalState || "",
            administrativeState: iface.AdministrativeState || "",
            onlineState: iface.OnlineState || "",
            hasDefaultRoute: gateway !== "—",
            ipv4: ipv4,
            ipv6: ipv6,
            gateway: gateway,
            dns: dnsList.length > 0 ? dnsList.join(", ") : "—",
            mac: mac,
            driver: iface.Driver || "—",
            vendorModel: modelParts.join(" "),
            linkSpeed: root.formatSpeed(speedVal)
        };
    }

    function parseIwDeviceList(raw: string): var {
        const clean = stripAnsi(raw);
        const lines = clean.split("\n");
        let foundDevice = "";
        let powered = false;
        let mode = "";

        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].trim();
            if (!line || line.startsWith("Devices") || line.startsWith("Name") || line.startsWith("-")) {
                continue;
            }
            const parts = line.split(/\s+/);
            if (parts.length >= 4 && parts[1].indexOf(":") !== -1) {
                foundDevice = parts[0];
                powered = (parts[2].toLowerCase() === "on");
                mode = parts[4] || "";
                break;
            }
        }

        return {
            available: foundDevice !== "",
            device: foundDevice,
            powered: powered,
            mode: mode
        };
    }

    function parseIwKnownNetworks(raw: string): var {
        const clean = stripAnsi(raw);
        const lines = clean.split("\n");
        const map = {};
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i];
            const trimmed = line.trim();
            if (!trimmed || trimmed.startsWith("Known Networks") || trimmed.startsWith("Name") || trimmed.startsWith("-")) {
                continue;
            }
            const m = line.match(/^\s*(.+?)\s{2,}(psk|open|8021x|wep|unknown)\s+(yes|no)\b/i);
            if (m) {
                map[m[1].trim()] = true;
            }
        }
        return map;
    }

    function parseIwStationShow(raw: string): var {
        const clean = stripAnsi(raw);
        const lines = clean.split("\n");
        const info = {
            state: "disconnected",
            ssid: "",
            ipv4: "",
            security: "",
            frequency: "",
            rssi: 0,
            txBitrate: ""
        };
        for (let i = 0; i < lines.length; i++) {
            const m = lines[i].match(/^\s*([A-Za-z0-9 \-]+?)\s{2,}(.+?)\s*$/);
            if (!m) continue;
            const key = m[1].trim().toLowerCase();
            const val = m[2].trim();
            if (key === "state") info.state = val.toLowerCase();
            else if (key === "connected network") info.ssid = val;
            else if (key === "ipv4 address") info.ipv4 = val;
            else if (key === "security") info.security = val;
            else if (key === "frequency") info.frequency = val;
            else if (key === "rssi" || key === "averagerssi") {
                const r = parseInt(val, 10);
                if (!isNaN(r)) info.rssi = r;
            } else if (key === "txbitrate") {
                info.txBitrate = val;
            }
        }
        return info;
    }

    function parseIwNetworks(raw: string, knownMap: var): var {
        const clean = stripAnsi(raw);
        const lines = clean.split("\n");
        const seen = {};
        const list = [];

        for (let i = 0; i < lines.length; i++) {
            const line = lines[i];
            const trimmed = line.trim();
            if (!trimmed || trimmed.startsWith("Available networks") || trimmed.startsWith("Network name") || trimmed.startsWith("-")) {
                continue;
            }

            let connected = false;
            let ssid = "";
            let security = "open";
            let rssi = -70;
            let signal = 50;

            const dbmsMatch = line.match(/^\s*(>)?\s*(.+?)\s{2,}(psk|open|8021x|wep|unknown)\s+(-?\d+)\s*dBm\s*$/i);
            if (dbmsMatch) {
                connected = Boolean(dbmsMatch[1]);
                ssid = dbmsMatch[2].trim();
                security = dbmsMatch[3].toLowerCase();
                rssi = parseInt(dbmsMatch[4], 10);
                signal = rssiToPercent(rssi);
            } else {
                const starsMatch = line.match(/^\s*(>)?\s*(.+?)\s{2,}(psk|open|8021x|wep|unknown)\s+([*]+)\s*$/i);
                if (!starsMatch) continue;
                connected = Boolean(starsMatch[1]);
                ssid = starsMatch[2].trim();
                security = starsMatch[3].toLowerCase();
                signal = Math.min(100, starsMatch[4].length * 25);
            }

            if (!ssid || seen[ssid]) continue;
            seen[ssid] = true;

            list.push({
                ssid: ssid,
                security: security,
                secured: security !== "open",
                signal: signal,
                rssi: rssi,
                connected: connected,
                known: Boolean(knownMap[ssid])
            });
        }

        list.sort((a, b) => {
            if (a.connected !== b.connected) return a.connected ? -1 : 1;
            if (a.known !== b.known) return a.known ? -1 : 1;
            return b.signal - a.signal;
        });

        return list;
    }

    function finalizeIwdState(iwDev: var): void {
        const ifaces = parseNetworkctlInterfaces();
        const detailsList = [];
        let wiredInfo = null;
        let wifiNetInfo = null;

        for (let i = 0; i < ifaces.length; i++) {
            const d = extractInterfaceDetails(ifaces[i]);
            if (!d || d.type === "loopback") continue;
            detailsList.push(d);
            if (d.type === "ether" && (!wiredInfo || d.hasDefaultRoute || d.operationalState === "routable")) {
                wiredInfo = d;
            } else if (d.type === "wlan" && (!wifiNetInfo || d.name === iwDev.device)) {
                wifiNetInfo = d;
            }
        }

        const iwdActive = (root.backend === "iwd" && root._hasIwctl);
        const knownMap = iwdActive ? parseIwKnownNetworks(root._iwKnownOutput) : {};
        root._knownSsids = knownMap;

        const station = iwdActive ? parseIwStationShow(root._iwStationOutput) : {
            state: "disconnected",
            ssid: "",
            ipv4: "",
            security: "",
            frequency: "",
            rssi: 0,
            txBitrate: ""
        };
        const networks = (iwdActive && iwDev.available && iwDev.powered)
            ? parseIwNetworks(root._iwNetworksOutput, knownMap)
            : [];

        root.wifiAvailable = iwdActive && (iwDev.available || (wifiNetInfo !== null));
        root.wifiDevice = iwdActive ? (iwDev.device || (wifiNetInfo ? wifiNetInfo.name : "")) : "";
        root.wifiEnabled = (iwdActive && iwDev.available) ? iwDev.powered : false;
        root.wifiNetworks = networks;

        root.wiredAvailable = wiredInfo !== null;
        root.wiredDevice = wiredInfo ? wiredInfo.name : "";
        root.wiredConnected = wiredInfo !== null && (
            wiredInfo.hasDefaultRoute ||
            wiredInfo.operationalState === "routable" ||
            wiredInfo.onlineState === "online"
        );

        const wifiConnected = root.wifiEnabled && station.state === "connected" && station.ssid !== "";
        const preferWifi = wifiConnected && (!root.wiredConnected || (wifiNetInfo && wifiNetInfo.hasDefaultRoute && !(wiredInfo && wiredInfo.hasDefaultRoute)));

        if (preferWifi) {
            const sig = networks.find(n => n.ssid === station.ssid)?.signal ?? rssiToPercent(station.rssi);
            root.connectionType = "wifi";
            root.isOnline = true;
            root.internetEnabled = true;
            root.primaryLabel = station.ssid;
            root.statusLabel = "Connected";
            root.activeConnection = {
                type: "wifi",
                interfaceName: root.wifiDevice,
                name: station.ssid,
                status: (wifiNetInfo && wifiNetInfo.onlineState === "online") ? "Online" : "Connected",
                ipAddress: (wifiNetInfo && wifiNetInfo.ipv4 !== "—") ? wifiNetInfo.ipv4 : (station.ipv4 || "—"),
                ipv6Address: wifiNetInfo ? wifiNetInfo.ipv6 : "",
                gateway: wifiNetInfo ? wifiNetInfo.gateway : "—",
                dns: wifiNetInfo ? wifiNetInfo.dns : "—",
                macAddress: wifiNetInfo ? wifiNetInfo.mac : "—",
                linkSpeed: station.txBitrate || (wifiNetInfo ? wifiNetInfo.linkSpeed : "—"),
                driver: wifiNetInfo ? wifiNetInfo.driver : "—",
                vendorModel: wifiNetInfo ? wifiNetInfo.vendorModel : "",
                frequency: formatFrequency(station.frequency),
                security: station.security || "WPA2",
                signal: sig,
                rssi: station.rssi
            };
        } else if (root.wiredConnected && wiredInfo) {
            root.connectionType = "ethernet";
            root.isOnline = true;
            root.internetEnabled = true;
            root.primaryLabel = "Ethernet";
            root.statusLabel = "Connected";
            root.activeConnection = {
                type: "ethernet",
                interfaceName: wiredInfo.name,
                name: "Ethernet",
                status: wiredInfo.onlineState === "online" ? "Online" : "Connected",
                ipAddress: wiredInfo.ipv4,
                ipv6Address: wiredInfo.ipv6,
                gateway: wiredInfo.gateway,
                dns: wiredInfo.dns,
                macAddress: wiredInfo.mac,
                linkSpeed: wiredInfo.linkSpeed,
                driver: wiredInfo.driver,
                vendorModel: wiredInfo.vendorModel,
                frequency: "",
                security: "",
                signal: 100,
                rssi: 0
            };
        } else {
            root.connectionType = "none";
            root.isOnline = false;
            root.internetEnabled = root.wifiAvailable ? root.wifiEnabled : false;
            root.primaryLabel = (root.wifiAvailable && !root.wifiEnabled) ? "Wi-Fi Off" : "Disconnected";
            root.statusLabel = (root.wifiAvailable && !root.wifiEnabled) ? "Off" : "Disconnected";
            const fallback = wifiNetInfo || wiredInfo;
            root.activeConnection = {
                type: "none",
                interfaceName: fallback ? fallback.name : "",
                name: (root.wifiAvailable && !root.wifiEnabled) ? "Wi-Fi Disabled" : "Not Connected",
                status: (root.wifiAvailable && !root.wifiEnabled) ? "Off" : "Disconnected",
                ipAddress: "—",
                ipv6Address: "",
                gateway: "—",
                dns: "—",
                macAddress: fallback ? fallback.mac : "—",
                linkSpeed: "—",
                driver: fallback ? fallback.driver : "—",
                vendorModel: fallback ? fallback.vendorModel : "",
                frequency: "",
                security: "",
                signal: 0,
                rssi: 0
            };
        }

        root.refreshing = false;
    }

    function splitNmLine(line: string): var {
        // nmcli -t escapes literal ':' with '\:'
        const fields = [];
        let cur = "";
        for (let i = 0; i < line.length; i++) {
            const ch = line[i];
            if (ch === "\\" && i + 1 < line.length && (line[i + 1] === ":" || line[i + 1] === "\\")) {
                cur += line[i + 1];
                i++;
            } else if (ch === ":") {
                fields.push(cur);
                cur = "";
            } else {
                cur += ch;
            }
        }
        fields.push(cur);
        return fields;
    }

    function finalizeNmState(raw: string): void {
        const sections = { general: "", dev: "", con: "", wifi: "" };
        let current = "general";
        const lines = raw.split("\n");
        for (let i = 0; i < lines.length; i++) {
            const l = lines[i];
            if (l === "===DEV===") current = "dev";
            else if (l === "===CON===") current = "con";
            else if (l === "===WIFI===") current = "wifi";
            else sections[current] += (sections[current] ? "\n" : "") + l;
        }

        const genFields = splitNmLine(sections.general.trim());
        const nmWifiOn = (genFields[0] || "").toLowerCase() === "enabled";
        const nmNetOn = (genFields[1] || "").toLowerCase() === "enabled";

        let wifiDev = "";
        let wifiConnName = "";
        let wifiConnected = false;
        let wiredDev = "";
        let wiredConnName = "";
        let wiredConnected = false;

        const devLines = sections.dev.split("\n");
        for (let i = 0; i < devLines.length; i++) {
            const line = devLines[i].trim();
            if (!line) continue;
            const f = splitNmLine(line);
            const dev = f[0] || "";
            const type = (f[1] || "").toLowerCase();
            const state = (f[2] || "").toLowerCase();
            const conn = f[3] || "";
            if (type === "wifi" && !wifiDev) {
                wifiDev = dev;
                wifiConnected = state.indexOf("connected") === 0 && state !== "disconnected";
                wifiConnName = conn;
            } else if (type === "ethernet" && !wiredDev) {
                wiredDev = dev;
                wiredConnected = state.indexOf("connected") === 0 && state !== "disconnected";
                wiredConnName = conn;
            }
        }

        const knownMap = {};
        const conLines = sections.con.split("\n");
        for (let i = 0; i < conLines.length; i++) {
            const line = conLines[i].trim();
            if (!line) continue;
            const f = splitNmLine(line);
            if (f[0] && (f[1] || "").indexOf("wireless") !== -1) {
                knownMap[f[0]] = true;
            }
        }
        root._knownSsids = knownMap;

        const seenSsid = {};
        const wifiList = [];
        let activeWifiMeta = null;
        const wifiLines = sections.wifi.split("\n");
        for (let i = 0; i < wifiLines.length; i++) {
            const line = wifiLines[i].trim();
            if (!line) continue;
            const f = splitNmLine(line);
            const inUse = (f[0] || "").trim() === "*";
            const ssid = (f[1] || "").trim();
            if (!ssid || seenSsid[ssid]) continue;
            seenSsid[ssid] = true;
            const sec = (f[2] || "").trim();
            const sig = parseInt(f[3] || "0", 10) || 0;
            const chan = f[4] || "";
            const rate = f[5] || "";
            const item = {
                ssid: ssid,
                security: sec === "" || sec === "--" ? "open" : sec,
                secured: sec !== "" && sec !== "--",
                signal: sig,
                rssi: 0,
                connected: inUse,
                known: Boolean(knownMap[ssid]),
                rate: rate,
                chan: chan
            };
            if (inUse) activeWifiMeta = item;
            wifiList.push(item);
        }

        wifiList.sort((a, b) => {
            if (a.connected !== b.connected) return a.connected ? -1 : 1;
            if (a.known !== b.known) return a.known ? -1 : 1;
            return b.signal - a.signal;
        });

        const ifaces = parseNetworkctlInterfaces();
        let wiredNetInfo = null;
        let wifiNetInfo = null;
        for (let i = 0; i < ifaces.length; i++) {
            const d = extractInterfaceDetails(ifaces[i]);
            if (!d) continue;
            if (d.name === wiredDev) wiredNetInfo = d;
            if (d.name === wifiDev) wifiNetInfo = d;
        }

        root.wifiAvailable = wifiDev !== "";
        root.wifiDevice = wifiDev;
        root.wifiEnabled = root.wifiAvailable && nmWifiOn && nmNetOn;
        root.wifiNetworks = root.wifiEnabled ? wifiList : [];

        root.wiredAvailable = wiredDev !== "";
        root.wiredDevice = wiredDev;
        root.wiredConnected = wiredConnected;

        if (wifiConnected && (!wiredConnected || (wifiNetInfo && wifiNetInfo.hasDefaultRoute))) {
            root.connectionType = "wifi";
            root.isOnline = true;
            root.internetEnabled = true;
            root.primaryLabel = wifiConnName || (activeWifiMeta ? activeWifiMeta.ssid : "Wi-Fi");
            root.statusLabel = "Connected";
            root.activeConnection = {
                type: "wifi",
                interfaceName: wifiDev,
                name: root.primaryLabel,
                status: "Online",
                ipAddress: wifiNetInfo ? wifiNetInfo.ipv4 : "—",
                ipv6Address: wifiNetInfo ? wifiNetInfo.ipv6 : "",
                gateway: wifiNetInfo ? wifiNetInfo.gateway : "—",
                dns: wifiNetInfo ? wifiNetInfo.dns : "—",
                macAddress: wifiNetInfo ? wifiNetInfo.mac : "—",
                linkSpeed: activeWifiMeta && activeWifiMeta.rate ? activeWifiMeta.rate : (wifiNetInfo ? wifiNetInfo.linkSpeed : "—"),
                driver: wifiNetInfo ? wifiNetInfo.driver : "—",
                vendorModel: wifiNetInfo ? wifiNetInfo.vendorModel : "",
                frequency: activeWifiMeta && activeWifiMeta.chan ? `Ch ${activeWifiMeta.chan}` : "",
                security: activeWifiMeta ? activeWifiMeta.security : "",
                signal: activeWifiMeta ? activeWifiMeta.signal : 0,
                rssi: 0
            };
        } else if (wiredConnected) {
            root.connectionType = "ethernet";
            root.isOnline = true;
            root.internetEnabled = true;
            root.primaryLabel = wiredConnName || "Ethernet";
            root.statusLabel = "Connected";
            root.activeConnection = {
                type: "ethernet",
                interfaceName: wiredDev,
                name: root.primaryLabel,
                status: "Online",
                ipAddress: wiredNetInfo ? wiredNetInfo.ipv4 : "—",
                ipv6Address: wiredNetInfo ? wiredNetInfo.ipv6 : "",
                gateway: wiredNetInfo ? wiredNetInfo.gateway : "—",
                dns: wiredNetInfo ? wiredNetInfo.dns : "—",
                macAddress: wiredNetInfo ? wiredNetInfo.mac : "—",
                linkSpeed: wiredNetInfo ? wiredNetInfo.linkSpeed : "—",
                driver: wiredNetInfo ? wiredNetInfo.driver : "—",
                vendorModel: wiredNetInfo ? wiredNetInfo.vendorModel : "",
                frequency: "",
                security: "",
                signal: 100,
                rssi: 0
            };
        } else {
            root.connectionType = "none";
            root.isOnline = false;
            root.internetEnabled = root.wifiAvailable ? root.wifiEnabled : nmNetOn;
            root.primaryLabel = (root.wifiAvailable && !root.wifiEnabled) ? "Wi-Fi Off" : "Disconnected";
            root.statusLabel = root.wifiEnabled ? "Disconnected" : "Off";
            const fallback = wifiNetInfo || wiredNetInfo;
            root.activeConnection = {
                type: "none",
                interfaceName: fallback ? fallback.name : "",
                name: root.primaryLabel,
                status: root.statusLabel,
                ipAddress: "—",
                ipv6Address: "",
                gateway: "—",
                dns: "—",
                macAddress: fallback ? fallback.mac : "—",
                linkSpeed: "—",
                driver: fallback ? fallback.driver : "—",
                vendorModel: fallback ? fallback.vendorModel : "",
                frequency: "",
                security: "",
                signal: 0,
                rssi: 0
            };
        }

        root.refreshing = false;
    }
}
