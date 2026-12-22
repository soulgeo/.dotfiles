.pragma library
.import "helpers.js" as Helpers

function splitNmLine(line) {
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

function buildState(raw, networkctlJson, speedsMap) {
    const sections = { general: "", dev: "", con: "", wifi: "" };
    let current = "general";
    const lines = (raw || "").split("\n");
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

    const ifaces = Helpers.parseNetworkctlInterfaces(networkctlJson);
    let wiredNetInfo = null;
    let wifiNetInfo = null;
    for (let i = 0; i < ifaces.length; i++) {
        const d = Helpers.extractInterfaceDetails(ifaces[i], speedsMap);
        if (!d) continue;
        if (d.name === wiredDev) wiredNetInfo = d;
        if (d.name === wifiDev) wifiNetInfo = d;
    }

    const wifiAvailable = wifiDev !== "";
    const wifiEnabled = wifiAvailable && nmWifiOn && nmNetOn;
    const wiredAvailable = wiredDev !== "";

    let connectionType = "none";
    let isOnline = false;
    let internetEnabled = wifiAvailable ? wifiEnabled : nmNetOn;
    let primaryLabel = (wifiAvailable && !wifiEnabled) ? "Wi-Fi Off" : "Disconnected";
    let statusLabel = wifiEnabled ? "Disconnected" : "Off";
    let activeConnection;

    if (wifiConnected && (!wiredConnected || (wifiNetInfo && wifiNetInfo.hasDefaultRoute))) {
        connectionType = "wifi";
        isOnline = true;
        internetEnabled = true;
        primaryLabel = wifiConnName || (activeWifiMeta ? activeWifiMeta.ssid : "Wi-Fi");
        statusLabel = "Connected";
        activeConnection = {
            type: "wifi",
            interfaceName: wifiDev,
            name: primaryLabel,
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
        connectionType = "ethernet";
        isOnline = true;
        internetEnabled = true;
        primaryLabel = wiredConnName || "Ethernet";
        statusLabel = "Connected";
        activeConnection = {
            type: "ethernet",
            interfaceName: wiredDev,
            name: primaryLabel,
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
        const fallback = wifiNetInfo || wiredNetInfo;
        activeConnection = {
            type: "none",
            interfaceName: fallback ? fallback.name : "",
            name: primaryLabel,
            status: statusLabel,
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
        wifiDevice: wifiDev,
        wifiEnabled: wifiEnabled,
        wifiNetworks: wifiEnabled ? wifiList : [],
        wiredAvailable: wiredAvailable,
        wiredDevice: wiredDev,
        wiredConnected: wiredConnected,
        connectionType: connectionType,
        isOnline: isOnline,
        internetEnabled: internetEnabled,
        primaryLabel: primaryLabel,
        statusLabel: statusLabel,
        activeConnection: activeConnection
    };
}
