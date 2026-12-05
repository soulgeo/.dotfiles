import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root
    visible: false

    property var recentAppIds: []
    property bool historyLoaded: false

    signal updated()

    function recordLaunch(app) {
        if (!app) return;
        const id = app.id || app.name;
        if (!id) return;

        const base = Array.isArray(root.recentAppIds) ? root.recentAppIds : [];
        const list = base.filter(item => item !== id);
        list.unshift(id);
        if (list.length > 50) {
            list.length = 50;
        }

        root.recentAppIds = list;

        if (root.historyLoaded) {
            historyFile.setText(JSON.stringify(list, null, 2));
        }
    }

    function mruRank(app) {
        if (!app) return 999999;
        const id = app.id || app.name;
        const list = Array.isArray(root.recentAppIds) ? root.recentAppIds : [];
        const idx = list.indexOf(id);
        return idx >= 0 ? idx : 999999;
    }

    Process {
        id: ensureCacheDirProc
        command: ["mkdir", "-p", Quickshell.env("HOME") + "/.cache/quickshell"]
        running: true

        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0) {
                historyFile.reload();
            }
        }
    }

    FileView {
        id: historyFile
        path: Quickshell.env("HOME") + "/.cache/quickshell/launcher_history.json"
        preload: true

        onLoaded: {
            try {
                const raw = historyFile.text();
                if (raw && raw.trim() !== "") {
                    const parsed = JSON.parse(raw);
                    if (Array.isArray(parsed)) {
                        root.recentAppIds = parsed;
                    } else if (parsed && Array.isArray(parsed.recentAppIds)) {
                        root.recentAppIds = parsed.recentAppIds;
                    }
                }
                root.historyLoaded = true;
            } catch (e) {
                console.warn("[Launcher] Failed to parse launcher_history.json:", e);
            }
            root.updated();
        }

        onLoadFailed: (error) => {
            console.warn("[Launcher] Failed to load launcher_history.json:", error);
            if (error === FileViewError.FileNotFound) {
                root.historyLoaded = true;
            }
            root.updated();
        }

        onSaveFailed: (error) => {
            console.warn("[Launcher] Failed to save launcher_history.json:", error);
        }
    }
}
