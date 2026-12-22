import QtQuick
import Quickshell.Io
import "../config"

Item {
    id: root
    visible: false

    property bool loading: false
    property bool hasData: false
    property string errorText: ""
    property double lastFetchedAt: 0

    property string locationName: ""
    property string tempC: "--"
    property string feelsLikeC: "--"
    property string minTempC: "--"
    property string maxTempC: "--"
    property string condition: ""
    property string humidity: "--"
    property string windKmph: "--"
    property string windDir: ""
    property int weatherCode: 0

    readonly property string configuredLocation: (Config.weatherLocation || "").trim()

    readonly property string weatherIcon: iconForCode(weatherCode)

    function iconForCode(code: int): string {
        const hour = new Date().getHours();
        const isNight = hour < 6 || hour >= 20;

        if (code === 113) return isNight ? "󰖔" : "󰖙";
        if (code === 116) return isNight ? "󰼱" : "󰖕";
        if (code === 119 || code === 122) return "󰖐";
        if (code === 143 || code === 248 || code === 260) return "󰖑";
        if ([200, 386, 389, 392, 395].indexOf(code) !== -1) return "󰖓";
        if ([179, 182, 185, 227, 230, 323, 326, 329, 332, 335, 338, 368, 371, 374, 377].indexOf(code) !== -1) return "󰖘";
        if ([299, 302, 305, 308, 356, 359].indexOf(code) !== -1) return "󰖖";
        if ([176, 263, 266, 281, 284, 293, 296, 311, 314, 317, 320, 350, 353, 362, 365].indexOf(code) !== -1) return "󰖗";
        return "󰖐";
    }

    function buildUrl(): string {
        const loc = root.configuredLocation;
        const encoded = loc !== "" ? encodeURIComponent(loc) : "";
        return `https://wttr.in/${encoded}?format=j1`;
    }

    function refresh(): void {
        if (fetchProc.running) {
            fetchProc.running = false;
        }
        root.loading = true;
        root.errorText = "";
        fetchProc.command = ["curl", "-sS", "--max-time", "8", root.buildUrl()];
        fetchProc.running = true;
    }

    function refreshIfStale(): void {
        const ageMs = Date.now() - root.lastFetchedAt;
        if (!root.hasData || root.errorText !== "" || ageMs > 5 * 60 * 1000) {
            refresh();
        }
    }

    onConfiguredLocationChanged: {
        locationDebounce.restart();
    }

    Timer {
        id: locationDebounce
        interval: 400
        repeat: false
        onTriggered: root.refresh()
    }

    Timer {
        id: pollTimer
        interval: 15 * 60 * 1000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    Component.onCompleted: refresh()

    Process {
        id: fetchProc

        stdout: StdioCollector {
            id: stdoutCollector
            waitForEnd: true
        }

        stderr: StdioCollector {
            id: stderrCollector
            waitForEnd: true
        }

        onExited: (exitCode, exitStatus) => {
            root.loading = false;
            if (exitCode !== 0) {
                root.errorText = "Weather unavailable";
                return;
            }
            try {
                const payload = JSON.parse(stdoutCollector.text);
                const current = payload.current_condition && payload.current_condition[0];
                if (!current) {
                    root.errorText = "Weather unavailable";
                    return;
                }
                const area = payload.nearest_area && payload.nearest_area[0];
                const areaValue = area && area.areaName && area.areaName[0]
                    ? String(area.areaName[0].value || "").trim()
                    : "";
                const today = payload.weather && payload.weather[0];

                root.tempC = String(current.temp_C ?? "--");
                root.feelsLikeC = String(current.FeelsLikeC ?? "--");
                root.condition = current.weatherDesc && current.weatherDesc[0]
                    ? String(current.weatherDesc[0].value || "").trim()
                    : "";
                root.weatherCode = parseInt(current.weatherCode || "0", 10) || 0;
                root.humidity = String(current.humidity ?? "--");
                root.windKmph = String(current.windspeedKmph ?? "--");
                root.windDir = String(current.winddir16Point ?? "");
                root.minTempC = today && today.mintempC !== undefined ? String(today.mintempC) : "--";
                root.maxTempC = today && today.maxtempC !== undefined ? String(today.maxtempC) : "--";
                root.locationName = areaValue !== ""
                    ? areaValue
                    : (root.configuredLocation !== "" ? root.configuredLocation : "Local");
                root.hasData = true;
                root.errorText = "";
                root.lastFetchedAt = Date.now();
            } catch (err) {
                root.errorText = "Weather parse error";
            }
        }
    }
}
