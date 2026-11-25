//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import "bar"
import "settings"
import "power"
import "launcher"

Scope {
    // qmllint disable uncreatable-type
    id: root

    // Active overlay identifier ("" = none open)
    property string activeOverlay: ""
    readonly property int focusedWorkspaceId: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1

    onFocusedWorkspaceIdChanged: {
        root.closeOverlays();
    }

    function toggleOverlay(name) {
        root.activeOverlay = (root.activeOverlay === name) ? "" : name
    }

    function closeOverlays() {
        root.activeOverlay = ""
    }

    // Expose IPC endpoints for external control (CLI, Hyprland binds, scripts)
    IpcHandler {
        target: "overlay"

        function toggle(name: string) {
            root.toggleOverlay(name);
        }

        function open(name: string) {
            root.activeOverlay = name;
        }

        function close() {
            root.closeOverlays();
        }
    }

    Bar {
        launcherOpen: root.activeOverlay === "launcher"
        settingsOpen: root.activeOverlay === "settings"
        powerMenuOpen: root.activeOverlay === "power"
        onLauncherClicked: root.toggleOverlay("launcher")
        onSettingsClicked: root.toggleOverlay("settings")
        onPowerClicked: root.toggleOverlay("power")
        onEmptyClicked: root.closeOverlays()
    }

    LauncherOverlay {
        isOpen: root.activeOverlay === "launcher"
        onCloseRequested: root.closeOverlays()
    }

    SettingsOverlay {
        isOpen: root.activeOverlay === "settings"
        onCloseRequested: root.closeOverlays()
    }

    PowerOverlay {
        isOpen: root.activeOverlay === "power"
        onCloseRequested: root.closeOverlays()
    }
}
