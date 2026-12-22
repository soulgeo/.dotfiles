.pragma library
.import "helpers.js" as Helpers

function parseDeviceList(raw) {
    const clean = Helpers.stripAnsi(raw);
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

function parseKnownNetworks(raw) {
    const clean = Helpers.stripAnsi(raw);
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

function parseStationShow(raw) {
    const clean = Helpers.stripAnsi(raw);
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

function parseNetworks(raw, knownMap) {
    const clean = Helpers.stripAnsi(raw);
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
            signal = Helpers.rssiToPercent(rssi);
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

function buildState(params) {
    const iwDev = params.iwDev;
    const iwdActive = params.iwdActive;
    const ifaces = Helpers.parseNetworkctlInterfaces(params.networkctlJson);

    let wiredInfo = null;
    let wifiNetInfo = null;

    for (let i = 0; i < ifaces.length; i++) {
        const d = Helpers.extractInterfaceDetails(ifaces[i], params.speedsMap);
        if (!d || d.type === "loopback") continue;
        if (d.type === "ether" && (!wiredInfo || d.hasDefaultRoute || d.operationalState === "routable")) {
            wiredInfo = d;
        } else if (d.type === "wlan" && (!wifiNetInfo || d.name === iwDev.device)) {
            wifiNetInfo = d;
        }
    }

    const knownMap = iwdActive ? parseKnownNetworks(params.knownOutput) : {};
    const station = iwdActive ? parseStationShow(params.stationOutput) : {
        state: "disconnected",
        ssid: "",
        ipv4: "",
        security: "",
        frequency: "",
        rssi: 0,
        txBitrate: ""
    };
    const networks = (iwdActive && iwDev.available && iwDev.powered)
        ? parseNetworks(params.networksOutput, knownMap)
        : [];

    const wifiAvailable = iwdActive && (iwDev.available || (wifiNetInfo !== null));
    const wifiDevice = iwdActive ? (iwDev.device || (wifiNetInfo ? wifiNetInfo.name : "")) : "";
    const wifiEnabled = (iwdActive && iwDev.available) ? iwDev.powered : false;

    const wiredAvailable = wiredInfo !== null;
    const wiredDevice = wiredInfo ? wiredInfo.name : "";
    const wiredConnected = wiredInfo !== null && (
        wiredInfo.hasDefaultRoute ||
        wiredInfo.operationalState === "routable" ||
        wiredInfo.onlineState === "online"
    );

    const wifiConnected = wifiEnabled && station.state === "connected" && station.ssid !== "";
    const preferWifi = wifiConnected && (!wiredConnected || (wifiNetInfo && wifiNetInfo.hasDefaultRoute && !(wiredInfo && wiredInfo.hasDefaultRoute)));

    let connectionType = "none";
    let isOnline = false;
    let internetEnabled = wifiAvailable ? wifiEnabled : false;
    let primaryLabel = (wifiAvailable && !wifiEnabled) ? "Wi-Fi Off" : "Disconnected";
    let statusLabel = (wifiAvailable && !wifiEnabled) ? "Off" : "Disconnected";
    let activeConnection;

    if (preferWifi) {
        const matched = networks.find(n => n.ssid === station.ssid);
        const sig = matched ? matched.signal : Helpers.rssiToPercent(station.rssi);
        connectionType = "wifi";
        isOnline = true;
        internetEnabled = true;
        primaryLabel = station.ssid;
        statusLabel = "Connected";
        activeConnection = {
            type: "wifi",
            interfaceName: wifiDevice,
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
            frequency: Helpers.formatFrequency(station.frequency),
            security: station.security || "WPA2",
            signal: sig,
            rssi: station.rssi
        };
    } else if (wiredConnected && wiredInfo) {
        connectionType = "ethernet";
        isOnline = true;
        internetEnabled = true;
        primaryLabel = "Ethernet";
        statusLabel = "Connected";
        activeConnection = {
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
        const fallback = wifiNetInfo || wiredInfo;
        activeConnection = {
            type: "none",
            interfaceName: fallback ? fallback.name : "",
            name: (wifiAvailable && !wifiEnabled) ? "Wi-Fi Disabled" : "Not Connected",
            status: (wifiAvailable && !wifiEnabled) ? "Off" : "Disconnected",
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

    return {
        knownSsids: knownMap,
        wifiAvailable: wifiAvailable,
        wifiDevice: wifiDevice,
        wifiEnabled: wifiEnabled,
        wifiNetworks: networks,
        wiredAvailable: wiredAvailable,
        wiredDevice: wiredDevice,
        wiredConnected: wiredConnected,
        connectionType: connectionType,
        isOnline: isOnline,
        internetEnabled: internetEnabled,
        primaryLabel: primaryLabel,
        statusLabel: statusLabel,
        activeConnection: activeConnection
    };
}
