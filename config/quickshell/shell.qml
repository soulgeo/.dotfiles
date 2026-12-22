//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import "services"
import "modules/bar"
import "modules/home"
import "modules/settings"
import "modules/power"
import "modules/launcher"
import "modules/notifications"

Scope {
    // qmllint disable uncreatable-type
    id: root

    // Active overlay identifier ("" = none open)
    property string activeOverlay: ""
    readonly property int focusedWorkspaceId: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1

    onFocusedWorkspaceIdChanged: {
        root.closeOverlays();
    }

    function toggleOverlay(name: string): void {
        root.activeOverlay = (root.activeOverlay === name) ? "" : name;
    }

    function closeOverlays(): void {
        root.activeOverlay = "";
    }

    function openSettingsMenu(viewName: string): void {
        settingsOverlay.openTo(viewName);
        root.activeOverlay = "settings";
    }

    function toggleSettingsMenu(viewName: string): void {
        if (root.activeOverlay === "settings" && settingsOverlay.activeView === viewName) {
            root.closeOverlays();
            return;
        }
        root.openSettingsMenu(viewName);
    }

    function openLauncherTab(tabIndex: int): void {
        if (tabIndex < 0) return;

        const isAlreadyOpen = (root.activeOverlay === "launcher");

        if (isAlreadyOpen && launcherOverlay.activeTab === tabIndex) {
            root.closeOverlays();
            return;
        }

        if (!isAlreadyOpen) {
            launcherOverlay.activeTab = tabIndex;
            root.activeOverlay = "launcher";
        }

        launcherOverlay.switchTab(tabIndex);
        Qt.callLater(() => {
            launcherOverlay.syncTabIndicator(!isAlreadyOpen);
            if (tabIndex === 0) {
                launcherOverlay.syncIndicator(!isAlreadyOpen);
            }
        });
    }

    // Expose IPC endpoints for external control (CLI, Hyprland binds, scripts)
    IpcHandler {
        target: "overlay"

        function toggle(name: string): void {
            const key = (name || "").toLowerCase();
            if (key === "themes" || key === "theme") {
                root.openLauncherTab(1);
                return;
            }
            if (key === "wallpapers" || key === "wallpaper") {
                root.openLauncherTab(2);
                return;
            }
            if (key === "launcher" || key === "apps") {
                root.openLauncherTab(0);
                return;
            }
            if (key === "notifications" || key === "notification") {
                root.toggleSettingsMenu("notifications");
                return;
            }
            if (key === "internet" || key === "wifi" || key === "network") {
                root.toggleSettingsMenu("internet");
                return;
            }
            if (key === "settings") {
                root.toggleSettingsMenu("main");
                return;
            }
            if (key === "home") {
                root.toggleOverlay("home");
                return;
            }
            root.toggleOverlay(name);
        }

        function open(name: string): void {
            const key = (name || "").toLowerCase();
            if (key === "themes" || key === "theme") {
                launcherOverlay.activeTab = 1;
                root.activeOverlay = "launcher";
                launcherOverlay.switchTab(1);
                return;
            }
            if (key === "wallpapers" || key === "wallpaper") {
                launcherOverlay.activeTab = 2;
                root.activeOverlay = "launcher";
                launcherOverlay.switchTab(2);
                return;
            }
            if (key === "launcher" || key === "apps") {
                launcherOverlay.activeTab = 0;
                root.activeOverlay = "launcher";
                launcherOverlay.switchTab(0);
                return;
            }
            if (key === "notifications" || key === "notification") {
                root.openSettingsMenu("notifications");
                return;
            }
            if (key === "internet" || key === "wifi" || key === "network") {
                root.openSettingsMenu("internet");
                return;
            }
            if (key === "settings") {
                root.openSettingsMenu("main");
                return;
            }
            if (key === "home") {
                root.activeOverlay = "home";
                return;
            }
            root.activeOverlay = name;
        }

        function close(): void {
            root.closeOverlays();
        }
    }

    NetworkService {
        id: networkService
        active: root.activeOverlay === "settings"
    }

    BrightnessService {
        id: brightnessService
        active: root.activeOverlay === "settings"
    }

    MpdService {
        id: mpdService
    }

    Bar {
        launcherOpen: root.activeOverlay === "launcher"
        homeOpen: root.activeOverlay === "home"
        settingsOpen: root.activeOverlay === "settings"
        powerMenuOpen: root.activeOverlay === "power"
        networkService: networkService
        brightnessService: brightnessService
        mpdService: mpdService
        dndEnabled: notificationManager.dndEnabled
        onLauncherClicked: root.openLauncherTab(0)
        onHomeClicked: root.toggleOverlay("home")
        onSettingsClicked: root.toggleOverlay("settings")
        onPowerClicked: root.toggleOverlay("power")
        onEmptyClicked: root.closeOverlays()
    }

    HomeOverlay {
        isOpen: root.activeOverlay === "home"
        mpdService: mpdService
        onCloseRequested: root.closeOverlays()
    }

    LauncherOverlay {
        id: launcherOverlay
        isOpen: root.activeOverlay === "launcher"
        onCloseRequested: root.closeOverlays()
    }

    SettingsOverlay {
        id: settingsOverlay
        isOpen: root.activeOverlay === "settings"
        notifications: notificationManager
        networkService: networkService
        brightnessService: brightnessService
        onCloseRequested: root.closeOverlays()
    }

    PowerOverlay {
        isOpen: root.activeOverlay === "power"
        onCloseRequested: root.closeOverlays()
    }

    Notifications {
        id: notificationManager
        centerOpen: root.activeOverlay === "settings" && settingsOverlay.activeView === "notifications"
        onOpenCenterRequested: root.openSettingsMenu("notifications")
        onCloseCenterRequested: root.closeOverlays()
        onToggleCenterRequested: root.toggleSettingsMenu("notifications")
    }
}
