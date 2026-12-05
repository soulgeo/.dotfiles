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
    readonly property int cardHeight: 88
    readonly property int scrollMargin: 8

    property var filteredThemes: []
    property var darkThemes: []
    property var lightThemes: []

    property bool darkExpanded: Theme.mode === "dark"
    property bool lightExpanded: Theme.mode === "light"

    // Selection state: selectedIndex === -1 targets the section header itself.
    property string selectedSection: "dark"
    property int selectedIndex: 0
    property int preferredColumn: 0

    readonly property int themeColumns: 3

    signal insertModeRequested()
    signal normalModeRequested()

    function focusSearch() {
        searchBar.focusInput();
    }

    function reset() {
        searchBar.clear();
        root.themeSearchText = "";
        root.darkExpanded = Theme.mode === "dark";
        root.lightExpanded = Theme.mode === "light";
        root.updateFilteredThemes(true);
    }

    function onActivated() {
        root.updateFilteredThemes(true);
    }

    function onClosed() {
        scrollAnim.stop();
    }

    function isSearching() {
        return (root.themeSearchText || "").trim().length > 0;
    }

    function themesForSection(section) {
        return section === "dark" ? root.darkThemes : root.lightThemes;
    }

    function isSectionVisible(section) {
        if (root.isSearching()) {
            return root.themesForSection(section).length > 0;
        }
        return true;
    }

    function isSectionExpanded(section) {
        if (root.isSearching()) {
            return root.themesForSection(section).length > 0;
        }
        return section === "dark" ? root.darkExpanded : root.lightExpanded;
    }

    function isSectionGridActive(section) {
        return root.isSectionVisible(section) &&
            root.isSectionExpanded(section) &&
            root.themesForSection(section).length > 0;
    }

    function setSectionExpanded(section, expanded) {
        if (section === "dark") {
            root.darkExpanded = expanded;
        } else {
            root.lightExpanded = expanded;
        }
    }

    function rowTargetIndex(section, row, col) {
        const count = root.themesForSection(section).length;
        if (count === 0) return -1;
        const rowStart = row * root.themeColumns;
        if (rowStart >= count) return count - 1;
        const rowEnd = Math.min(count - 1, rowStart + root.themeColumns - 1);
        return rowStart + Math.min(Math.max(0, col), rowEnd - rowStart);
    }

    function lastRowIndex(section) {
        const count = root.themesForSection(section).length;
        if (count === 0) return -1;
        return Math.floor((count - 1) / root.themeColumns);
    }

    function handleNormalKey(event) {
        if (event.key === Qt.Key_H || event.key === Qt.Key_Left) {
            root.moveHorizontal(-1, false);
            event.accepted = true;
        } else if (event.key === Qt.Key_L || event.key === Qt.Key_Right) {
            root.moveHorizontal(1, false);
            event.accepted = true;
        } else if (event.key === Qt.Key_J || event.key === Qt.Key_Down) {
            root.moveVertical(1);
            event.accepted = true;
        } else if (event.key === Qt.Key_K || event.key === Qt.Key_Up) {
            root.moveVertical(-1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            root.activateSelection();
            event.accepted = true;
        }
    }

    function ensureSelectionVisible(snap, peekFirstRow) {
        if (root.filteredThemes.length === 0 && !root.isSectionVisible("dark") && !root.isSectionVisible("light")) {
            return;
        }

        const viewH = themeFlickable.height;
        if (viewH <= 0) return;

        const sectionItem = sectionsRepeater.itemAt(root.selectedSection === "dark" ? 0 : 1);
        if (!sectionItem || !sectionItem.visible) return;

        let itemTop = 0;
        let itemBottom = 0;

        if (root.selectedIndex < 0) {
            itemTop = sectionItem.y + sectionItem.headerItem.y;
            itemBottom = itemTop + sectionItem.headerItem.height;
            if (peekFirstRow && sectionItem.gridActive) {
                itemBottom = Math.max(
                    itemBottom,
                    sectionItem.y + sectionItem.gridItem.y + sectionItem.gridItem.cellHeight
                );
            }
        } else {
            const themes = root.themesForSection(root.selectedSection);
            if (root.selectedIndex >= themes.length || !sectionItem.gridActive) return;
            const row = Math.floor(root.selectedIndex / root.themeColumns);
            itemTop = sectionItem.y + sectionItem.gridItem.y + row * sectionItem.gridItem.cellHeight;
            itemBottom = itemTop + sectionItem.gridItem.cellHeight;
        }

        const maxY = Math.max(0, themeFlickable.contentHeight - viewH);
        const baseY = (!snap && scrollAnim.running) ? scrollAnim.to : themeFlickable.contentY;
        const margin = root.scrollMargin;

        let nextY = baseY;
        if (itemBottom > baseY + viewH - margin) {
            nextY = itemBottom - viewH + margin;
        } else if (itemTop < baseY + margin) {
            nextY = itemTop - margin;
        }

        if (root.selectedSection === "dark" && (root.selectedIndex < 0 || (root.isSearching() && Math.floor(root.selectedIndex / root.themeColumns) === 0))) {
            nextY = 0;
        }

        nextY = Math.max(0, Math.min(maxY, nextY));

        if (snap) {
            scrollAnim.stop();
            themeFlickable.contentY = nextY;
        } else if (Math.abs(nextY - themeFlickable.contentY) > 0.5) {
            scrollAnim.stop();
            scrollAnim.to = nextY;
            scrollAnim.start();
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

        root.darkThemes = results.filter(t => t.mode === "dark");
        root.lightThemes = results.filter(t => t.mode === "light");
        root.filteredThemes = root.darkThemes.concat(root.lightThemes);

        if (results.length === 0) {
            root.selectedSection = "dark";
            root.selectedIndex = -1;
            root.preferredColumn = 0;
            return;
        }

        if (selectCurrent) {
            const darkIdx = root.darkThemes.findIndex(t => t.id === Theme.currentTheme);
            if (darkIdx >= 0) {
                if (!root.isSearching()) root.darkExpanded = true;
                root.selectedSection = "dark";
                root.selectedIndex = darkIdx;
                root.preferredColumn = darkIdx % root.themeColumns;
                Qt.callLater(() => root.ensureSelectionVisible(true, false));
                return;
            }

            const lightIdx = root.lightThemes.findIndex(t => t.id === Theme.currentTheme);
            if (lightIdx >= 0) {
                if (!root.isSearching()) root.lightExpanded = true;
                root.selectedSection = "light";
                root.selectedIndex = lightIdx;
                root.preferredColumn = lightIdx % root.themeColumns;
                Qt.callLater(() => root.ensureSelectionVisible(true, false));
                return;
            }
        }

        if (root.isSectionGridActive("dark")) {
            root.selectedSection = "dark";
            root.selectedIndex = 0;
            root.preferredColumn = 0;
        } else if (root.isSectionGridActive("light")) {
            root.selectedSection = "light";
            root.selectedIndex = 0;
            root.preferredColumn = 0;
        } else {
            root.selectedSection = root.isSectionVisible("dark") ? "dark" : "light";
            root.selectedIndex = -1;
            root.preferredColumn = 0;
        }

        Qt.callLater(() => root.ensureSelectionVisible(true, false));
    }

    function moveHorizontal(delta, fromInsertMode) {
        if (root.filteredThemes.length === 0) return false;

        if (root.selectedIndex < 0) {
            if (root.isSearching() || fromInsertMode) return false;

            if (delta < 0 && root.isSectionExpanded(root.selectedSection)) {
                root.setSectionExpanded(root.selectedSection, false);
                Qt.callLater(() => root.ensureSelectionVisible(false, false));
            } else if (delta > 0 && !root.isSectionExpanded(root.selectedSection)) {
                root.setSectionExpanded(root.selectedSection, true);
                Qt.callLater(() => root.ensureSelectionVisible(false, true));
            }
            return true;
        }

        const themes = root.themesForSection(root.selectedSection);
        const nextIdx = root.selectedIndex + delta;
        if (nextIdx >= 0 && nextIdx < themes.length) {
            root.selectedIndex = nextIdx;
            root.preferredColumn = nextIdx % root.themeColumns;
            root.ensureSelectionVisible(false, false);
        }
        return true;
    }

    function moveVertical(deltaRow) {
        if (!root.isSectionVisible("dark") && !root.isSectionVisible("light")) return;

        const sec = root.selectedSection;

        if (deltaRow > 0) {
            if (root.selectedIndex < 0) {
                if (root.isSectionGridActive(sec)) {
                    root.selectedIndex = root.rowTargetIndex(sec, 0, root.preferredColumn);
                } else if (sec === "dark" && root.isSectionVisible("light")) {
                    root.selectedSection = "light";
                    root.selectedIndex = -1;
                }
            } else {
                const row = Math.floor(root.selectedIndex / root.themeColumns);
                const lastRow = root.lastRowIndex(sec);
                if (row < lastRow) {
                    root.selectedIndex = root.rowTargetIndex(sec, row + 1, root.preferredColumn);
                } else if (sec === "dark" && root.isSectionVisible("light")) {
                    root.selectedSection = "light";
                    root.selectedIndex = root.isSearching()
                        ? root.rowTargetIndex("light", 0, root.preferredColumn)
                        : -1;
                }
            }
        } else if (deltaRow < 0) {
            if (root.selectedIndex < 0) {
                if (sec === "light") {
                    if (root.isSectionGridActive("dark")) {
                        root.selectedSection = "dark";
                        root.selectedIndex = root.rowTargetIndex("dark", root.lastRowIndex("dark"), root.preferredColumn);
                    } else if (root.isSectionVisible("dark")) {
                        root.selectedSection = "dark";
                        root.selectedIndex = -1;
                    }
                }
            } else {
                const row = Math.floor(root.selectedIndex / root.themeColumns);
                if (row > 0) {
                    root.selectedIndex = root.rowTargetIndex(sec, row - 1, root.preferredColumn);
                } else if (root.isSearching()) {
                    if (sec === "light" && root.isSectionGridActive("dark")) {
                        root.selectedSection = "dark";
                        root.selectedIndex = root.rowTargetIndex("dark", root.lastRowIndex("dark"), root.preferredColumn);
                    }
                } else {
                    root.selectedIndex = -1;
                }
            }
        }

        root.ensureSelectionVisible(false, false);
    }

    function selectCard(section, index) {
        const themes = root.themesForSection(section);
        if (index < 0 || index >= themes.length) return;
        root.selectedSection = section;
        root.selectedIndex = index;
        root.preferredColumn = index % root.themeColumns;
    }

    function toggleSection(section, focusHeader) {
        if (root.isSearching()) return;

        const nextExpanded = !root.isSectionExpanded(section);
        root.setSectionExpanded(section, nextExpanded);

        if (focusHeader || (!nextExpanded && root.selectedSection === section && root.selectedIndex >= 0)) {
            root.selectedSection = section;
            root.selectedIndex = -1;
        }

        Qt.callLater(() => root.ensureSelectionVisible(false, nextExpanded));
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

    function activateSelection() {
        if (root.selectedIndex < 0) {
            if (!root.isSearching() && root.isSectionVisible(root.selectedSection)) {
                root.toggleSection(root.selectedSection, true);
            }
            return;
        }

        const themes = root.themesForSection(root.selectedSection);
        if (root.selectedIndex >= 0 && root.selectedIndex < themes.length) {
            const chosen = themes[root.selectedIndex];
            if (chosen && chosen.id) {
                root.selectTheme(chosen.id);
            }
        }
    }

    Connections {
        target: Theme
        function onThemeCatalogChanged() {
            root.updateFilteredThemes(!root.isSearching());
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
            root.updateFilteredThemes(!root.isSearching());
        }
        onSubmitted: root.activateSelection()
        onNavigationKeyPressed: (event) => {
            if (event.key === Qt.Key_Left) {
                event.accepted = root.moveHorizontal(-1, true);
            } else if (event.key === Qt.Key_Right) {
                event.accepted = root.moveHorizontal(1, true);
            } else if (event.key === Qt.Key_Down) {
                root.moveVertical(1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Up) {
                root.moveVertical(-1);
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

        NumberAnimation {
            id: scrollAnim
            target: themeFlickable
            property: "contentY"
            duration: 160
            easing.type: Easing.OutCubic
        }

        onFlickStarted: scrollAnim.stop()

        onContentHeightChanged: {
            const maxY = Math.max(0, contentHeight - height);
            if (contentY > maxY) {
                scrollAnim.stop();
                contentY = maxY;
            }
        }

        ColumnLayout {
            id: contentColumn

            width: themeFlickable.width
            spacing: 12

            Repeater {
                id: sectionsRepeater
                model: ["dark", "light"]

                delegate: ColumnLayout {
                    id: sectionRoot

                    required property string modelData

                    readonly property string sectionKey: modelData
                    readonly property string title: sectionKey === "dark" ? "Dark" : "Light"
                    readonly property var themes: root.themesForSection(sectionKey)
                    readonly property bool expanded: root.isSectionExpanded(sectionKey)
                    readonly property bool sectionVisible: root.isSectionVisible(sectionKey)
                    readonly property bool headerSelected: root.selectedSection === sectionKey && root.selectedIndex === -1 && !root.isSearching()
                    readonly property int selectedCardIndex: root.selectedSection === sectionKey ? root.selectedIndex : -1
                    readonly property bool gridActive: sectionVisible && expanded && themes.length > 0

                    readonly property alias headerItem: sectionHeader
                    readonly property alias gridItem: themeGridView

                    Layout.fillWidth: true
                    visible: sectionVisible
                    spacing: gridActive ? 12 : 0

                    Rectangle {
                        id: sectionHeader

                        Layout.fillWidth: true
                        Layout.preferredHeight: root.sectionHeaderHeight
                        color: Theme.bg2
                        border.width: sectionRoot.headerSelected ? 2 : 1
                        border.color: sectionRoot.headerSelected ? Theme.fg : "transparent"
                        z: 1

                        Behavior on border.color {
                            ColorAnimation {
                                duration: 120
                            }
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10

                            Text {
                                text: sectionRoot.title
                                font.family: "JetBrainsMono Nerd Font Propo"
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                color: (sectionRoot.headerSelected || headerMouse.containsMouse) ? Theme.fg : Theme.grey
                                Layout.fillWidth: true

                                Behavior on color {
                                    ColorAnimation {
                                        duration: 120
                                    }
                                }
                            }

                            Text {
                                text: sectionRoot.themes.length
                                font.family: "JetBrainsMono Nerd Font Propo"
                                font.pixelSize: 10
                                color: Theme.grey
                            }

                            Text {
                                text: sectionRoot.expanded ? "󰅀" : "󰅂"
                                font.pixelSize: 14
                                color: (sectionRoot.headerSelected || headerMouse.containsMouse) ? Theme.fg : Theme.grey
                            }
                        }

                        MouseArea {
                            id: headerMouse
                            anchors.fill: parent
                            z: 10
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.toggleSection(sectionRoot.sectionKey, true)
                        }
                    }

                    GridView {
                        id: themeGridView

                        Layout.fillWidth: true
                        Layout.preferredHeight: sectionRoot.gridActive
                            ? Math.ceil(sectionRoot.themes.length / root.themeColumns) * root.cardHeight
                            : 0
                        visible: sectionRoot.gridActive
                        interactive: false
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        cellWidth: Math.floor(width / root.themeColumns)
                        cellHeight: root.cardHeight

                        model: sectionRoot.themes

                        delegate: Item {
                            id: cardDelegate

                            required property var modelData
                            required property int index

                            width: themeGridView.cellWidth
                            height: themeGridView.cellHeight

                            readonly property bool isSelected: sectionRoot.selectedCardIndex === index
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
                                id: themeCard
                                anchors.fill: parent
                                anchors.margins: 4
                                color: c.bg || Theme.bg2
                                border.width: cardDelegate.isSelected ? 2 : 1
                                border.color: cardDelegate.isSelected ? Theme.fg : Theme.bg2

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
                                    visible: cardDelegate.isActiveTheme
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
                                            model: cardDelegate.swatchColors

                                            delegate: Rectangle {
                                                required property color modelData
                                                width: 10
                                                height: 10
                                                radius: 5
                                                color: modelData
                                            }
                                        }
                                    }

                                    // Theme Name
                                    Text {
                                        text: cardDelegate.modelData.name || cardDelegate.modelData.id || ""
                                        font.family: "JetBrainsMono Nerd Font Propo"
                                        font.pixelSize: 11
                                        font.weight: (cardDelegate.isSelected || cardDelegate.isActiveTheme) ? Font.DemiBold : Font.Normal
                                        color: cardDelegate.isSelected
                                            ? (cardDelegate.c.fg || Theme.fg)
                                            : (cardDelegate.c.grey || Theme.grey)
                                        horizontalAlignment: Text.AlignHCenter
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: root.selectCard(sectionRoot.sectionKey, cardDelegate.index)
                                    onClicked: {
                                        root.selectCard(sectionRoot.sectionKey, cardDelegate.index);
                                        root.selectTheme(cardDelegate.modelData.id);
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // Empty state when search yields no matches
        Item {
            anchors.centerIn: parent
            width: parent.width
            height: 120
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
