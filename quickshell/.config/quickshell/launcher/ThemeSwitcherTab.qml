import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../themes"

Item {
    id: root

    property bool isActive: false
    property bool isInsertMode: false
    readonly property bool supportsInsertMode: true

    property string themeSearchText: ""
    readonly property int sectionHeaderHeight: 32

    property var filteredThemes: []
    property var darkThemes: []
    property var lightThemes: []

    property bool darkExpanded: Theme.mode === "dark"
    property bool lightExpanded: Theme.mode === "light"

    property int selectedThemeIndex: 0

    readonly property int themeColumns: 3

    signal insertModeRequested()
    signal normalModeRequested()

    function focusSearch() {
        searchBar.focusInput();
    }

    function reset() {
        searchBar.clear();
        root.themeSearchText = "";
        root.updateFilteredThemes(true);
    }

    function onActivated() {
        root.updateFilteredThemes(true);
    }

    function onClosed() {}

    function handleNormalKey(event) {
        if (event.key === Qt.Key_H || event.key === Qt.Key_Left) {
            root.navigateThemeGrid(-1);
            event.accepted = true;
        } else if (event.key === Qt.Key_L || event.key === Qt.Key_Right) {
            root.navigateThemeGrid(1);
            event.accepted = true;
        } else if (event.key === Qt.Key_J || event.key === Qt.Key_Down) {
            root.navigateThemeGrid(root.themeColumns);
            event.accepted = true;
        } else if (event.key === Qt.Key_K || event.key === Qt.Key_Up) {
            root.navigateThemeGrid(-root.themeColumns);
            event.accepted = true;
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            root.applySelectedTheme();
            event.accepted = true;
        }
    }

    function positionSelectedTheme() {
        if (root.selectedThemeIndex < 0 ||
            root.selectedThemeIndex >= root.filteredThemes.length)
            return;

        const selected = root.filteredThemes[root.selectedThemeIndex];

        if (selected.mode === "dark") {
            const idx = root.darkThemes.findIndex(t => t.id === selected.id);
            if (idx >= 0)
                darkThemeGridView.positionViewAtIndex(idx, GridView.Contain);
        } else if (selected.mode === "light") {
            const idx = root.lightThemes.findIndex(t => t.id === selected.id);
            if (idx >= 0)
                lightThemeGridView.positionViewAtIndex(idx, GridView.Contain);
        }
    }

    function updateFilteredThemes(selectCurrent) {
        const catalog = Theme.themeCatalog || [];
        const q = (root.themeSearchText || "").trim().toLowerCase();

        const results = [];
        for (let i = 0; i < catalog.length; i++) {
            const item = catalog[i];
            if (!item) continue;
            const id = (item.id || "").toLowerCase();
            const name = (item.name || "").toLowerCase();
            if (q === "" || id.includes(q) || name.includes(q)) {
                results.push(item);
            }
        }

        root.darkThemes = results.filter(
            t => t.mode === "dark"
        );

        root.lightThemes = results.filter(
            t => t.mode === "light"
        );

        root.filteredThemes = root.darkThemes.concat(root.lightThemes);

        if (results.length === 0) {
            root.selectedThemeIndex = 0;
            return;
        }

        if (selectCurrent) {
            const activeIdx = results.findIndex(t => t.id === Theme.currentTheme);
            root.selectedThemeIndex = activeIdx >= 0 ? activeIdx : 0;
        } else {
            root.selectedThemeIndex = 0;
        }

        root.positionSelectedTheme();
    }

    function navigateThemeGrid(delta) {
        const count = root.filteredThemes.length;
        if (count === 0) return;

        const nextIdx = Math.max(0, Math.min(count - 1, root.selectedThemeIndex + delta));
        if (nextIdx === root.selectedThemeIndex) return;

        root.selectedThemeIndex = nextIdx;
        root.positionSelectedTheme();
    }

    function toggleSection(section) {
        if (section === "dark") {
            root.darkExpanded = !root.darkExpanded;
        } else {
            root.lightExpanded = !root.lightExpanded;
        }
    }

    function selectTheme(themeId) {
        if (!themeId) return;

        Theme.setTheme(themeId);

        if (themeSwitchProc.running) {
            themeSwitchProc.running = false;
        }
        themeSwitchProc.command = [Quickshell.env("HOME") + "/.local/bin/theme-switch", themeId];
        themeSwitchProc.running = true;
    }

    function applySelectedTheme() {
        if (root.selectedThemeIndex < 0 || root.selectedThemeIndex >= root.filteredThemes.length) return;
        const chosen = root.filteredThemes[root.selectedThemeIndex];
        if (chosen && chosen.id) {
            root.selectTheme(chosen.id);
        }
    }

    Connections {
        target: Theme
        function onThemeCatalogChanged() {
            root.updateFilteredThemes(root.themeSearchText === "");
        }
    }

    Process {
        id: themeSwitchProc

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                console.warn("[ThemeSwitcher] theme-switch exited with code:", exitCode);
            }
        }
    }

    Component.onCompleted: root.updateFilteredThemes(true)

    SearchBar {
        id: searchBar

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right

        placeholderText: "Search themes..."
        focused: root.isActive && root.isInsertMode

        onInsertModeEntered: root.insertModeRequested()
        onNormalModeRequested: root.normalModeRequested()
        onTextChanged: {
            root.themeSearchText = text;
            root.updateFilteredThemes(false);
        }
        onSubmitted: root.applySelectedTheme()
        onNavigationKeyPressed: (event) => {
            if (event.key === Qt.Key_Left) {
                root.navigateThemeGrid(-1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Right) {
                root.navigateThemeGrid(1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Down) {
                root.navigateThemeGrid(root.themeColumns);
                event.accepted = true;
            } else if (event.key === Qt.Key_Up) {
                root.navigateThemeGrid(-root.themeColumns);
                event.accepted = true;
            }
        }
    }

    Flickable {
        id: themeFlickable

        anchors.top: searchBar.bottom
        anchors.topMargin: 12
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom

        contentWidth: width
        contentHeight: contentColumn.implicitHeight

        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: contentColumn

            width: themeFlickable.width
            spacing: 12

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 32
                color: Theme.bg2
                z: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10

                    Text {
                        text: "Dark"
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        color: Theme.fg
                        Layout.fillWidth: true
                    }

                    Text {
                        text: root.darkThemes.length
                        font.pixelSize: 10
                        color: Theme.grey
                    }

                    Text {
                        text: root.darkExpanded ? "󰅀" : "󰅂"
                        font.pixelSize: 14
                        color: Theme.grey
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    z: 10
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.toggleSection("dark")
                    }
                }
            }

            GridView {
                id: darkThemeGridView
                Layout.fillWidth: true
                Layout.preferredHeight: root.darkExpanded
                    ? Math.ceil(root.darkThemes.length / root.themeColumns) * 88
                    : 0
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                cellWidth: Math.floor(width / root.themeColumns)
                cellHeight: 88

                model: root.darkThemes

                delegate: Item {
                    width: darkThemeGridView.cellWidth
                    height: darkThemeGridView.cellHeight

                    readonly property int globalThemeIndex:
                        root.filteredThemes.findIndex(t => t.id === modelData.id)

                    readonly property bool isSelected:
                        root.selectedThemeIndex === globalThemeIndex
                    readonly property bool isActiveTheme: Theme.currentTheme === modelData.id
                    readonly property var c: modelData.colors || {}
                    readonly property var swatchColors: [
                        c.red || Theme.red,
                        c.orange || Theme.orange,
                        c.yellow || Theme.yellow,
                        c.green || Theme.green,
                        c.blue || Theme.blue,
                        c.purple || Theme.purple
                    ]

                    Rectangle {
                        id: darkThemeCard
                        anchors.fill: parent
                        anchors.margins: 4
                        radius: 6
                        color: c.bg || Theme.bg2
                        border.width: isSelected ? 2 : 1
                        border.color: isSelected ? Theme.fg : Theme.bg2

                        Behavior on border.color {
                            ColorAnimation {
                                duration: 120
                            }
                        }

                        // Top-right dot indicator for the currently active theme
                        Rectangle {
                            width: 6
                            height: 6
                            radius: 3
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.topMargin: 6
                            anchors.rightMargin: 6
                            color: c.accent || Theme.accent
                            visible: isActiveTheme
                        }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 8
                            spacing: 8

                            // Centered row of 6 color palette circles
                            Row {
                                Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
                                Layout.topMargin: 6
                                spacing: 5

                                Repeater {
                                    model: swatchColors

                                    delegate: Rectangle {
                                        width: 10
                                        height: 10
                                        radius: 5
                                        color: modelData
                                    }
                                }
                            }

                            // Theme Name
                            Text {
                                text: modelData.name || modelData.id || ""
                                font.family: "JetBrainsMono Nerd Font Propo"
                                font.pixelSize: 11
                                font.weight: (isSelected || isActiveTheme) ? Font.DemiBold : Font.Normal
                                color: isSelected
                                    ? (c.fg || Theme.fg)
                                    : (c.grey || Theme.grey)
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: {
                                root.selectedThemeIndex = globalThemeIndex;
                            }
                            onClicked: {
                                root.selectedThemeIndex = globalThemeIndex;
                                root.selectTheme(modelData.id);
                            }
                        }
                    }
                }


            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 32
                color: Theme.bg2
                z: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10

                    Text {
                        text: "Light"
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        color: Theme.fg
                        Layout.fillWidth: true
                    }

                    Text {
                        text: root.lightThemes.length
                        font.pixelSize: 10
                        color: Theme.grey
                    }

                    Text {
                        text: root.lightExpanded ? "󰅀" : "󰅂"
                        font.pixelSize: 14
                        color: Theme.grey
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    z: 10
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.toggleSection("light")
                    }
                }
            }

            GridView {
                id: lightThemeGridView
                Layout.fillWidth: true
                Layout.preferredHeight: root.lightExpanded
                    ? Math.ceil(root.lightThemes.length / root.themeColumns) * 88
                    : 0
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                cellWidth: Math.floor(width / root.themeColumns)
                cellHeight: 88

                model: root.lightThemes

                delegate: Item {
                    width: lightThemeGridView.cellWidth
                    height: lightThemeGridView.cellHeight

                    readonly property int globalThemeIndex:
                        root.filteredThemes.findIndex(t => t.id === modelData.id)

                    readonly property bool isSelected:
                        root.selectedThemeIndex === globalThemeIndex
                    readonly property bool isActiveTheme: Theme.currentTheme === modelData.id
                    readonly property var c: modelData.colors || {}
                    readonly property var swatchColors: [
                        c.red || Theme.red,
                        c.orange || Theme.orange,
                        c.yellow || Theme.yellow,
                        c.green || Theme.green,
                        c.blue || Theme.blue,
                        c.purple || Theme.purple
                    ]

                    Rectangle {
                        id: lightThemeCard
                        anchors.fill: parent
                        anchors.margins: 4
                        radius: 6
                        color: c.bg || Theme.bg2
                        border.width: isSelected ? 2 : 1
                        border.color: isSelected ? Theme.fg : Theme.bg2

                        Behavior on border.color {
                            ColorAnimation {
                                duration: 120
                            }
                        }

                        // Top-right dot indicator for the currently active theme
                        Rectangle {
                            width: 6
                            height: 6
                            radius: 3
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.topMargin: 6
                            anchors.rightMargin: 6
                            color: c.accent || Theme.accent
                            visible: isActiveTheme
                        }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 8
                            spacing: 8

                            // Centered row of 6 color palette circles
                            Row {
                                Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
                                Layout.topMargin: 6
                                spacing: 5

                                Repeater {
                                    model: swatchColors

                                    delegate: Rectangle {
                                        width: 10
                                        height: 10
                                        radius: 5
                                        color: modelData
                                    }
                                }
                            }

                            // Theme Name
                            Text {
                                text: modelData.name || modelData.id || ""
                                font.family: "JetBrainsMono Nerd Font Propo"
                                font.pixelSize: 11
                                font.weight: (isSelected || isActiveTheme) ? Font.DemiBold : Font.Normal
                                color: isSelected
                                    ? (c.fg || Theme.fg)
                                    : (c.grey || Theme.grey)
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: {
                                root.selectedThemeIndex = globalThemeIndex;
                            }
                            onClicked: {
                                root.selectedThemeIndex = globalThemeIndex;
                                root.selectTheme(modelData.id);
                            }
                        }
                    }
                }
            }

            // Empty state when search yields no matches
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: root.filteredThemes.length === 0

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 8

                    Text {
                        text: "󰏘"
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 28
                        color: Theme.grey
                        Layout.alignment: Qt.AlignHCenter
                    }

                    Text {
                        text: "No themes found"
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 13
                        color: Theme.grey
                        Layout.alignment: Qt.AlignHCenter
                    }
                }
            }

        }
    }
}
