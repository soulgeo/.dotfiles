import QtQuick
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import "../themes"
import "../config"

Item {
    id: root

    readonly property bool supportsInsertMode: false

    property int selectedIndex: 0
    property string activeWallpaperFile: ""
    readonly property int columns: 2

    readonly property string themeKey: (Theme.currentTheme || "ashen").trim()
    readonly property string wallpaperDir: `${Quickshell.env("HOME")}/wallpaper/${root.themeKey}`
    readonly property string prefFilePath: `${Quickshell.env("HOME")}/.cache/wallpaper_preference/${root.themeKey}`

    onThemeKeyChanged: {
        root.selectedIndex = 0;
        root.activeWallpaperFile = "";
        prefReader.reload();
    }

    function reset() {
        prefReader.reload();
        Qt.callLater(() => syncSelectionToActive());
    }

    function onClosed() {
        // Nothing special needed on close; keep selection state
    }

    function syncSelectionToActive() {
        if (folderModel.count <= 0) {
            root.selectedIndex = 0;
            return;
        }
        if (root.activeWallpaperFile !== "") {
            for (let i = 0; i < folderModel.count; i++) {
                if (folderModel.get(i, "fileName") === root.activeWallpaperFile) {
                    root.selectedIndex = i;
                    gridView.positionViewAtIndex(i, GridView.Contain);
                    return;
                }
            }
        }
        root.selectedIndex = Math.max(0, Math.min(folderModel.count - 1, root.selectedIndex));
    }

    function navigateGrid(delta) {
        const count = folderModel.count;
        if (count <= 0) return;

        const nextIdx = Math.max(0, Math.min(count - 1, root.selectedIndex + delta));
        if (nextIdx === root.selectedIndex) return;

        root.selectedIndex = nextIdx;
        gridView.positionViewAtIndex(nextIdx, GridView.Contain);
    }

    function applyWallpaperAt(index) {
        if (index < 0 || index >= folderModel.count) return;

        const fileName = folderModel.get(index, "fileName");
        const filePath = folderModel.get(index, "filePath");
        if (!fileName || !filePath) return;

        root.selectedIndex = index;
        root.activeWallpaperFile = fileName;

        // Persist preference for theme-switch
        savePrefProc.command = [
            "sh", "-c",
            `mkdir -p "$HOME/.cache/wallpaper_preference" && printf '%s\n' "$1" > "$HOME/.cache/wallpaper_preference/$2"`,
            "--",
            fileName,
            root.themeKey
        ];
        savePrefProc.running = false;
        savePrefProc.running = true;

        // Apply immediately with awww (matching theme-switch transition settings)
        applyWallpaperProc.command = [
            "awww", "img", filePath,
            "--transition-type", "fade",
            "--transition-fps", Config.fps,
            "--transition-duration", "0.2"
        ];
        applyWallpaperProc.running = false;
        applyWallpaperProc.running = true;
    }

    function handleNormalKey(event) {
        if (event.key === Qt.Key_H || event.key === Qt.Key_Left) {
            root.navigateGrid(-1);
            event.accepted = true;
        } else if (event.key === Qt.Key_L || event.key === Qt.Key_Right) {
            root.navigateGrid(1);
            event.accepted = true;
        } else if (event.key === Qt.Key_J || event.key === Qt.Key_Down) {
            root.navigateGrid(root.columns);
            event.accepted = true;
        } else if (event.key === Qt.Key_K || event.key === Qt.Key_Up) {
            root.navigateGrid(-root.columns);
            event.accepted = true;
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            root.applyWallpaperAt(root.selectedIndex);
            event.accepted = true;
        }
    }

    FolderListModel {
        id: folderModel
        folder: Qt.resolvedUrl(root.wallpaperDir)
        nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.gif"]
        showDirs: false
        showDotAndDotDot: false
        sortField: FolderListModel.Name

        onCountChanged: root.syncSelectionToActive()
    }

    FileView {
        id: prefReader
        path: root.prefFilePath
        preload: true

        onLoaded: {
            root.activeWallpaperFile = text().trim();
            root.syncSelectionToActive();
        }

        onLoadFailed: {
            root.activeWallpaperFile = "";
        }
    }

    Process {
        id: savePrefProc
        onExited: (exitCode) => {
            if (exitCode !== 0) {
                console.warn("[WallpaperPicker] Failed to save wallpaper preference, exit code:", exitCode);
            }
        }
    }

    Process {
        id: applyWallpaperProc
        onExited: (exitCode) => {
            if (exitCode !== 0) {
                console.warn("[WallpaperPicker] awww img failed with exit code:", exitCode);
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 10

        // Header showing active theme key & wallpaper count
        RowLayout {
            Layout.fillWidth: true

            Text {
                text: `Wallpapers · ${root.themeKey}`
                font.family: "JetBrainsMono Nerd Font Propo"
                font.pixelSize: 13
                font.weight: Font.DemiBold
                color: Theme.fg
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            Text {
                text: `${folderModel.count}`
                font.family: "JetBrainsMono Nerd Font Propo"
                font.pixelSize: 11
                color: Theme.grey
            }
        }

        // Wallpaper Thumbnail Grid
        GridView {
            id: gridView
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            readonly property int cellGap: 8
            cellWidth: Math.floor(width / root.columns)
            cellHeight: 112

            model: folderModel

            delegate: Item {
                width: gridView.cellWidth
                height: gridView.cellHeight

                readonly property bool isSelected: root.selectedIndex === index
                readonly property bool isActive: root.activeWallpaperFile === fileName

                Rectangle {
                    anchors.fill: parent
                    anchors.rightMargin: (index % root.columns === root.columns - 1) ? 0 : gridView.cellGap
                    anchors.bottomMargin: gridView.cellGap
                    color: Theme.bg2
                    clip: true
                    border.width: isSelected ? 2 : 1
                    border.color: isSelected ? Theme.accent : (isActive ? Theme.accent_dim : "transparent")

                    Behavior on border.color {
                        ColorAnimation {
                            duration: 120
                        }
                    }

                    Image {
                        anchors.fill: parent
                        anchors.margins: parent.border.width
                        source: fileUrl
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: true
                        sourceSize.width: 240
                        sourceSize.height: 160
                    }

                    // Active indicator dot in top-right corner
                    Rectangle {
                        width: 7
                        height: 7
                        radius: 4
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.margins: 6
                        color: Theme.accent
                        visible: isActive
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: root.selectedIndex = index
                        onClicked: root.applyWallpaperAt(index)
                    }
                }
            }

            // Empty state when folder has no matching images
            Item {
                anchors.centerIn: parent
                width: parent.width
                height: 120
                visible: folderModel.count === 0

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 8

                    Text {
                        text: "󰸉"
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 28
                        color: Theme.grey
                        Layout.alignment: Qt.AlignHCenter
                    }

                    Text {
                        text: `No wallpapers in ${root.themeKey}`
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 12
                        color: Theme.grey
                        Layout.alignment: Qt.AlignHCenter
                    }
                }
            }
        }
    }
}
