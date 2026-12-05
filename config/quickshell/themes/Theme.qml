pragma Singleton
import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string themesDir: `${Quickshell.env("HOME")}/.config/themes/palettes`

    property string currentTheme: {
        const envTheme = Quickshell.env("QS_THEME");
        return (envTheme && envTheme.trim() !== "") ? envTheme.trim() : "ashen";
    }

    property var availableThemes: []
    property var themeCatalog: []
    property var _parsedThemes: ({})

    property string mode: "dark"

    property color bg: "#121212"
    Behavior on bg { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }

    property color bg2: "#1e1e1e"
    Behavior on bg2 { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }

    property color fg: "#d5d5d5"
    Behavior on fg { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }

    property color accent_dim: "#b14242"
    Behavior on accent_dim { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }

    property color accent: "#df6464"
    Behavior on accent { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }

    property color warning: "#d87c4a"
    Behavior on warning { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }

    property color warning_dim: "#c4693d"
    Behavior on warning_dim { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }

    property color warning_alt: "#e49a44"
    Behavior on warning_alt { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }

    property color success: "#629c7d"
    Behavior on success { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }

    property color black: "#121212"
    Behavior on black { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }

    property color grey: "#858595"
    Behavior on grey { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }

    property color white: "#d5d5d5"
    Behavior on white { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }

    property color red: "#df6464"
    Behavior on red { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }

    property color green: "#629c7d"
    Behavior on green { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }

    property color yellow: "#e49a44"
    Behavior on yellow { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }

    property color orange: "#d87c4a"
    Behavior on orange { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }

    property color blue: "#4a8b8b"
    Behavior on blue { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }

    property color purple: "#89492a"
    Behavior on purple { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }

    property color cyan: "#4a8b8b"
    Behavior on cyan { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }

    FolderListModel {
        id: themeFolder
        folder: Qt.resolvedUrl(root.themesDir)
        nameFilters: ["*.json"]
        showDirs: false
        sortField: FolderListModel.Name

        onCountChanged: root.refreshThemeList()
    }

    function refreshThemeList(): void {
        const names = [];
        for (let i = 0; i < themeFolder.count; i++) {
            const fileName = themeFolder.get(i, "fileName");
            if (fileName && fileName.endsWith(".json")) {
                names.push(fileName.slice(0, -5));
            }
        }
        availableThemes = names;
        rebuildCatalog();
    }

    function rebuildCatalog(): void {
        const list = [];
        for (let i = 0; i < availableThemes.length; i++) {
            const id = availableThemes[i];
            const entry = _parsedThemes[id];
            if (entry) {
                list.push(entry);
            } else {
                list.push({
                    id: id,
                    name: id,
                    colors: {
                        bg: "#121212",
                        bg2: "#1e1e1e",
                        fg: "#d5d5d5",
                        accent_dim: "#b14242",
                        accent: "#df6464",
                        warning: "#d87c4a",
                        warning_dim: "#c4693d",
                        warning_alt: "#e49a44",
                        success: "#629c7d",
                        black: "#121212",
                        grey: "#858595",
                        white: "#d5d5d5",
                        red: "#df6464",
                        green: "#629c7d",
                        yellow: "#e49a44",
                        orange: "#d87c4a",
                        blue: "#4a8b8b",
                        purple: "#89492a",
                        cyan: "#4a8b8b"
                    }
                });
            }
        }
        themeCatalog = list;
    }

    // Preload all theme JSON metadata for the theme switcher swatches
    Instantiator {
        model: root.availableThemes

        delegate: FileView {
            required property string modelData
            path: `${root.themesDir}/${modelData}.json`
            preload: true

        onLoaded: {
            try {
                const data = JSON.parse(text());
                const c = data.colors ?? data;
                const updated = Object.assign({}, root._parsedThemes);

                updated[modelData] = {
                    id: modelData,
                    name: data.name || modelData,
                    mode: data.mode || "dark",
                    colors: c
                };

                root._parsedThemes = updated;
                root.rebuildCatalog();
            } catch (err) {
                console.warn("Failed to parse theme preview JSON:", modelData, err);
            }
        }
        }
    }

    FileView {
        id: themeReader
        path: `${root.themesDir}/${root.currentTheme}.json`
        watchChanges: true

        onLoaded: root.applyJsonText(text())
        onLoadFailed: {
            if (root.currentTheme !== "default") {
                root.currentTheme = "default";
            }
        }
    }

    FileView {
        id: activeThemeStateFile
        path: `${Quickshell.env("HOME")}/.cache/theme-switch/current_theme`
        preload: true
        watchChanges: true

        onLoaded: {
            const saved = text().trim();
            if (saved && saved !== root.currentTheme) {
                root.currentTheme = saved;
            }
        }

        onLoadFailed: {
            if (!root.currentTheme) {
                root.currentTheme = "ashen";
            }
        }
    }

    function applyJsonText(rawText: string): void {
        try {
            const data = JSON.parse(rawText);
            const c = data.colors ?? data;

            if (data.mode) mode = data.mode;

            if (c.bg) bg = c.bg;
            if (c.bg2) bg2 = c.bg2;
            if (c.fg) fg = c.fg;
            if (c.accent_dim) accent_dim = c.accent_dim;
            if (c.accent) accent = c.accent;
            if (c.warning) warning = c.warning;
            if (c.warning_dim) warning_dim = c.warning_dim;
            if (c.warning_alt) warning_alt = c.warning_alt;
            if (c.success) success = c.success;
            if (c.black) black = c.black;
            if (c.grey) grey = c.grey;
            if (c.white) white = c.white;
            if (c.red) red = c.red;
            if (c.green) green = c.green;
            if (c.yellow) yellow = c.yellow;
            if (c.orange) orange = c.orange;
            if (c.blue) blue = c.blue;
            if (c.purple) purple = c.purple;
            if (c.cyan) cyan = c.cyan;
        } catch (err) {
            console.warn("Failed to parse theme JSON:", root.currentTheme, err);
        }
    }

    function setTheme(name: string): void {
        if (!name || name === currentTheme) return;
        currentTheme = name;
    }

    Component.onCompleted: refreshThemeList()
}
