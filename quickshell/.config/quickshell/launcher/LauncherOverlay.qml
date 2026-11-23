import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import "../common"

BaseOverlay {
    id: root

    cardWidth: 360
    cardHeight: 470
    alignment: "top-left"
    slideDirection: "left"

    property string searchText: ""
    property int selectedIndex: 0
    property var filteredApps: []
    property var recentAppIds: []
    property bool historyLoaded: false

    // Vim modal navigation state
    property bool isInsertMode: false
    property real lastJTime: 0

    // Ensure cache directory exists before reading/writing history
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

    // Persistent storage for most recently used apps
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
            root.updateFilteredApps();
        }

        onLoadFailed: (error) => {
            // Do NOT overwrite existing history on transient load errors
            console.warn("[Launcher] Failed to load launcher_history.json:", error);
            if (error === FileViewError.FileNotFound) {
                root.historyLoaded = true;
            }
            root.updateFilteredApps();
        }

        onSaveFailed: (error) => {
            console.warn("[Launcher] Failed to save launcher_history.json:", error);
        }
    }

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

    function getMruRank(app) {
        if (!app) return 999999;
        const id = app.id || app.name;
        const list = Array.isArray(root.recentAppIds) ? root.recentAppIds : [];
        const idx = list.indexOf(id);
        return idx >= 0 ? idx : 999999;
    }

    function updateFilteredApps() {
        const apps = DesktopEntries.applications.values || [];
        const q = (root.searchText || "").trim().toLowerCase();

        const results = [];
        for (let i = 0; i < apps.length; i++) {
            const app = apps[i];
            if (!app || app.noDisplay) continue;

            const name = (app.name || "").toLowerCase();
            const generic = (app.genericName || "").toLowerCase();
            const comment = (app.comment || "").toLowerCase();

            if (q === "") {
                results.push({ app: app, score: 0 });
            } else if (name.startsWith(q)) {
                results.push({ app: app, score: 3 });
            } else if (name.includes(q)) {
                results.push({ app: app, score: 2 });
            } else if (generic.includes(q) || comment.includes(q)) {
                results.push({ app: app, score: 1 });
            }
        }

        if (q !== "") {
            results.sort((a, b) => {
                if (b.score !== a.score) return b.score - a.score;
                const rankA = root.getMruRank(a.app);
                const rankB = root.getMruRank(b.app);
                if (rankA !== rankB) return rankA - rankB;
                return a.app.name.localeCompare(b.app.name);
            });
        } else {
            results.sort((a, b) => {
                const rankA = root.getMruRank(a.app);
                const rankB = root.getMruRank(b.app);
                if (rankA !== rankB) return rankA - rankB;
                return a.app.name.localeCompare(b.app.name);
            });
        }

        root.filteredApps = results.map(item => item.app);
        root.selectedIndex = 0;
        if (appsListView.count > 0) {
            appsListView.positionViewAtBeginning();
        }
    }

    function launchApp(app) {
        if (!app) return;
        root.recordLaunch(app);
        root.closeRequested();
        app.execute();
    }

    function enterInsertMode() {
        root.isInsertMode = true;
        searchInput.forceActiveFocus();
    }

    function enterNormalMode() {
        root.isInsertMode = false;
        root.card.forceActiveFocus();
    }

    // Normal Mode Key Handling (received when search input is not focused)
    onKeyPressed: (event) => {
        if (root.isInsertMode) return;

        if (event.key === Qt.Key_J || event.key === Qt.Key_Down) {
            if (root.filteredApps.length > 0) {
                root.selectedIndex = (root.selectedIndex + 1) % root.filteredApps.length;
                appsListView.positionViewAtIndex(root.selectedIndex, ListView.Contain);
            }
            event.accepted = true;
        } else if (event.key === Qt.Key_K || event.key === Qt.Key_Up) {
            if (root.filteredApps.length > 0) {
                root.selectedIndex = (root.selectedIndex - 1 + root.filteredApps.length) % root.filteredApps.length;
                appsListView.positionViewAtIndex(root.selectedIndex, ListView.Contain);
            }
            event.accepted = true;
        } else if (event.key === Qt.Key_I) {
            root.enterInsertMode();
            event.accepted = true;
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            if (root.selectedIndex >= 0 && root.selectedIndex < root.filteredApps.length) {
                root.launchApp(root.filteredApps[root.selectedIndex]);
            }
            event.accepted = true;
        }
    }

    onIsOpenChanged: {
        if (isOpen) {
            searchInput.text = "";
            root.searchText = "";
            root.updateFilteredApps();
            root.enterNormalMode();
        }
    }

    Component.onCompleted: {
        root.updateFilteredApps();
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 12

        // --- Search Bar Header ---
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 42
            radius: 0
            color: "#1c1c24"
            border.color: root.isInsertMode ? "#89b4fa" : "#2e2e38"
            border.width: 1

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                spacing: 8

                // Text Input
                TextInput {
                    id: searchInput
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    color: "#EEEEEE"
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 13
                    clip: true
                    selectByMouse: true
                    selectionColor: "#3b4261"
                    selectedTextColor: "#FFFFFF"

                    Text {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        text: "Search applications..."
                        color: "#6c7086"
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 12
                        visible: !searchInput.text && !searchInput.inputMethodComposing
                    }

                    onActiveFocusChanged: {
                        if (activeFocus) {
                            root.isInsertMode = true;
                        }
                    }

                    onTextChanged: {
                        root.searchText = text;
                        root.updateFilteredApps();
                    }

                    // Pressing Esc in Insert mode switches back to Normal mode
                    Keys.onEscapePressed: (event) => {
                        root.enterNormalMode();
                        event.accepted = true;
                    }

                    Keys.onPressed: (event) => {
                        // Quick 'j' + 'k' (or 'J' + 'K') chord detection to exit insert mode
                        if (event.key === Qt.Key_J) {
                            root.lastJTime = Date.now();
                        } else if (event.key === Qt.Key_K) {
                            const now = Date.now();
                            if (now - root.lastJTime < 280) {
                                event.accepted = true;
                                root.lastJTime = 0;
                                // Strip the 'j' or 'J' that was typed immediately before 'k'
                                const pos = searchInput.cursorPosition;
                                if (pos > 0 && searchInput.text.charAt(pos - 1).toLowerCase() === 'j') {
                                    searchInput.text = searchInput.text.slice(0, pos - 1) + searchInput.text.slice(pos);
                                    searchInput.cursorPosition = Math.max(0, pos - 1);
                                } else if (searchInput.text.slice(-1).toLowerCase() === 'j') {
                                    searchInput.text = searchInput.text.slice(0, -1);
                                }
                                root.enterNormalMode();
                                return;
                            }
                        } else {
                            root.lastJTime = 0;
                        }

                        // Arrow keys navigation while in Insert Mode
                        if (event.key === Qt.Key_Down) {
                            if (root.filteredApps.length > 0) {
                                root.selectedIndex = (root.selectedIndex + 1) % root.filteredApps.length;
                                appsListView.positionViewAtIndex(root.selectedIndex, ListView.Contain);
                            }
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Up) {
                            if (root.filteredApps.length > 0) {
                                root.selectedIndex = (root.selectedIndex - 1 + root.filteredApps.length) % root.filteredApps.length;
                                appsListView.positionViewAtIndex(root.selectedIndex, ListView.Contain);
                            }
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            if (root.selectedIndex >= 0 && root.selectedIndex < root.filteredApps.length) {
                                root.launchApp(root.filteredApps[root.selectedIndex]);
                            }
                            event.accepted = true;
                        }
                    }
                }

                // Clear button when search text is present
                Text {
                    text: "󰅖"
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 14
                    color: clearMouse.containsMouse ? "#EEEEEE" : "#71717a"
                    visible: searchInput.text.length > 0
                    Layout.alignment: Qt.AlignVCenter

                    MouseArea {
                        id: clearMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            searchInput.text = "";
                            root.enterNormalMode();
                        }
                    }
                }
            }
        }

        // --- Applications List ---
        ListView {
            id: appsListView
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 4
            boundsBehavior: Flickable.StopAtBounds

            model: root.filteredApps

            delegate: Rectangle {
                id: delegateItem
                width: appsListView.width
                height: 48
                radius: 0

                readonly property bool isSelected: root.selectedIndex === index

                color: isSelected ? "#2a2a34" : (delegateMouse.containsMouse ? "#1c1c24" : "transparent")
                border.color: isSelected ? "#3b3b4a" : "transparent"
                border.width: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 12
                    spacing: 10

                    // Left indicator pill
                    Rectangle {
                        Layout.preferredWidth: 3
                        Layout.preferredHeight: 18
                        radius: 1.5
                        color: "#89b4fa"
                        opacity: delegateItem.isSelected ? 1.0 : 0.0
                    }

                    // App Icon
                    Item {
                        Layout.preferredWidth: 30
                        Layout.preferredHeight: 30
                        Layout.alignment: Qt.AlignVCenter

                        IconImage {
                            anchors.fill: parent
                            source: Quickshell.iconPath(modelData.icon, "application-x-executable")
                        }
                    }

                    // App Title & Generic Name
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 2

                        Text {
                            text: modelData.name || ""
                            font.family: "JetBrainsMono Nerd Font Propo"
                            font.pixelSize: 13
                            font.weight: delegateItem.isSelected ? Font.DemiBold : Font.Normal
                            color: delegateItem.isSelected ? "#FFFFFF" : "#EEEEEE"
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }

                        Text {
                            text: modelData.genericName || modelData.comment || ""
                            font.family: "JetBrainsMono Nerd Font Propo"
                            font.pixelSize: 11
                            color: "#858595"
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                            visible: text !== ""
                        }
                    }
                }

                MouseArea {
                    id: delegateMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: root.selectedIndex = index
                    onClicked: root.launchApp(modelData)
                }
            }

            // Empty state when search yields no matches
            Item {
                anchors.centerIn: parent
                width: parent.width
                height: 120
                visible: root.filteredApps.length === 0

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 8

                    Text {
                        text: "󰍉"
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 28
                        color: "#585b70"
                        Layout.alignment: Qt.AlignHCenter
                    }

                    Text {
                        text: "No applications found"
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 13
                        color: "#6c7086"
                        Layout.alignment: Qt.AlignHCenter
                    }
                }
            }
        }
    }
}
