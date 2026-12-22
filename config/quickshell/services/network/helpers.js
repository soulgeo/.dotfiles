.pragma library

function stripAnsi(str) {
    return (str || "").replace(/\x1b\[[0-9;]*m/g, "");
}

function formatSpeed(mbps) {
    if (!mbps || mbps <= 0) return "—";
    if (mbps >= 1000 && mbps % 1000 === 0) {
        return `${mbps / 1000} Gbps`;
    }
    return `${mbps} Mbps`;
}

function rssiToPercent(rssi) {
    if (isNaN(rssi)) return 0;
    return Math.max(0, Math.min(100, Math.round(2 * (rssi + 100))));
}

function formatFrequency(freqRaw) {
    const mhz = parseInt(freqRaw, 10);
    if (isNaN(mhz) || mhz <= 0) return freqRaw || "";
    if (mhz >= 5925) return `6 GHz (${mhz} MHz)`;
    if (mhz >= 4900) return `5 GHz (${mhz} MHz)`;
    if (mhz >= 2400) return `2.4 GHz (${mhz} MHz)`;
    return `${mhz} MHz`;
}

function parseNetworkctlInterfaces(jsonText) {
    if (!jsonText || jsonText.trim() === "") return [];
    try {
        const parsed = JSON.parse(jsonText);
        return parsed.Interfaces || [];
    } catch (err) {
        return [];
    }
}

function extractInterfaceDetails(iface, speedsMap) {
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

    const speedVal = (speedsMap && speedsMap[iface.Name]) || 0;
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
        linkSpeed: formatSpeed(speedVal)
    };
}
