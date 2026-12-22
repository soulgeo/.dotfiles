.pragma library

function formatDuration(sec) {
    if (isNaN(sec) || sec < 0) return "0:00";
    const total = Math.floor(sec);
    const hrs = Math.floor(total / 3600);
    const mins = Math.floor((total % 3600) / 60);
    const secs = total % 60;
    const padSecs = secs < 10 ? "0" + secs : String(secs);
    if (hrs > 0) {
        const padMins = mins < 10 ? "0" + mins : String(mins);
        return `${hrs}:${padMins}:${padSecs}`;
    }
    return `${mins}:${padSecs}`;
}

function wifiSignalIcon(signal, secured) {
    if (signal >= 75) return secured ? "󰤪" : "󰤨";
    if (signal >= 50) return secured ? "󰤧" : "󰤥";
    if (signal >= 25) return secured ? "󰤤" : "󰤢";
    return secured ? "󰤡" : "󰤟";
}
