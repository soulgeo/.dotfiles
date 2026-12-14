import QtQuick
import Quickshell.Services.UPower

BarButton {
    id: batteryRoot

    readonly property var laptopBattery: {
        const list = UPower.devices ? UPower.devices.values : [];
        for (let i = 0; i < list.length; i++) {
            const dev = list[i];
            if (dev && dev.isLaptopBattery && dev.isPresent) {
                return dev;
            }
        }
        return null;
    }

    readonly property bool hasLaptopBattery: laptopBattery !== null
    readonly property int batteryPercent: hasLaptopBattery
        ? Math.round(laptopBattery.percentage * 100)
        : 0
    readonly property bool isCharging: hasLaptopBattery
        && laptopBattery.state === UPowerDeviceState.Charging

    function batteryIconFor(pct, charging) {
        if (charging) return "";
        if (pct >= 90) return "";
        if (pct >= 75) return "";
        if (pct >= 50) return "";
        if (pct >= 25) return "";
        if (pct >= 10) return "";
        return "󰂃";
    }

    visible: hasLaptopBattery
    icon: batteryIconFor(batteryPercent, isCharging)
    iconSize: 16
    buttonWidth: 22
}
