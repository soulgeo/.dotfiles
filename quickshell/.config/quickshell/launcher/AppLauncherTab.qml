import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import "../components"
import "../themes"

Item {
    id: root

    property bool isOpen: false
    property bool isActive: false
    property bool isInsertMode: false
    readonly property bool supportsInsertMode: true

    property string searchText: ""
    property int selectedIndex: 0
    property var filteredApps: []

    property int barWidth: 3
    property int barHeight: 10
    property int stretchedHeight: 30
    property int halfDuration: 80
    property int rowHeight: 48
    property int scrollMargin: 8

    signal insertModeRequested()
    signal normalModeRequested()
    signal closeRequested()

    function focusSearch() {
        searchBar.focusInput();
    }

    function reset() {
        searchBar.clear();
        root.searchText = "";
        root.updateFilteredApps();
    }

    function onClosed() {
        scrollAnim.stop();
        verticalIndicator.visible = false;
    }

    function hideIndicator() {
        verticalIndicator.visible = false;
    }

    function handleNormalKey(event) {
        if (event.key === Qt.Key_J || event.key === Qt.Key_Down) {
            root.navigateToIndex(root.selectedIndex + 1, false);
            event.accepted = true;
        } else if (event.key === Qt.Key_K || event.key === Qt.Key_Up) {
            root.navigateToIndex(root.selectedIndex - 1, false);
            event.accepted = true;
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            root.launchSelectedApp();
            event.accepted = true;
        }
    }

    // --- Indicator Geometry & Scroll Helpers ---
    function itemStride() {
        return root.rowHeight + appsListView.spacing;
    }

    function maxContentY() {
        return Math.max(0, appsListView.contentHeight - appsListView.height);
    }

    function desiredContentYForIndex(idx, currentY) {
        if (idx < 0 || idx >= root.filteredApps.length) return currentY;

        const stride = itemStride();
        const itemTop = idx * stride;
        const itemBottom = itemTop + root.rowHeight;

        const viewTop = currentY + root.scrollMargin;
        const viewBottom = currentY + appsListView.height - root.scrollMargin;

        let nextY = currentY;
        if (itemBottom > viewBottom) {
            nextY = itemBottom - appsListView.height + root.scrollMargin;
        } else if (itemTop < viewTop) {
            nextY = itemTop - root.scrollMargin;
        }

        return Math.max(0, Math.min(maxContentY(), nextY));
    }

    function indicatorX() {
        return appsListView.x + 8;
    }

    function indicatorYForIndexAtContentY(idx, contentYPos) {
        if (idx < 0 || idx >= root.filteredApps.length) return 0;
        const stride = itemStride();
        const itemCenterInViewY = (idx * stride + root.rowHeight / 2) - contentYPos;
        return appsListView.y + itemCenterInViewY - root.barHeight / 2;
    }

    function indicatorYForIndex(idx) {
        return indicatorYForIndexAtContentY(idx, appsListView.contentY);
    }

    function syncIndicator(snap) {
        if (!root.isOpen || !root.isActive || root.filteredApps.length === 0 || root.selectedIndex < 0 || root.selectedIndex >= root.filteredApps.length) {
            verticalIndicator.visible = false;
            return;
        }
        verticalIndicator.x = indicatorX();
        const targetY = indicatorYForIndex(root.selectedIndex);
        if (snap || !verticalIndicator.visible) {
            verticalIndicator.snapTo(targetY);
        } else {
            verticalIndicator.moveTo(targetY);
        }
    }

    function navigateToIndex(nextIdx, snap) {
        if (!root.isActive || root.filteredApps.length === 0) {
            root.selectedIndex = 0;
            verticalIndicator.visible = false;
            return;
        }

        const count = root.filteredApps.length;
        const clamped = Math.max(0, Math.min(count - 1, nextIdx));

        if (!snap && clamped === root.selectedIndex) {
            return;
        }

        root.selectedIndex = clamped;

        if (snap) {
            scrollAnim.stop();
            appsListView.contentY = 0;
            Qt.callLater(() => root.syncIndicator(true));
            return;
        }

        const destY = desiredContentYForIndex(clamped, appsListView.contentY);

        if (Math.abs(destY - appsListView.contentY) > 0.5) {
            scrollAnim.stop();
            scrollAnim.to = destY;
            scrollAnim.start();
        }

        const targetIndicatorY = indicatorYForIndexAtContentY(clamped, destY);
        verticalIndicator.x = indicatorX();
        if (!verticalIndicator.visible) {
            verticalIndicator.snapTo(targetIndicatorY);
        } else {
            verticalIndicator.moveTo(targetIndicatorY);
        }
    }

    // --- MRU History & Filtering ---
    AppHistory {
        id: appHistory
        onUpdated: root.updateFilteredApps()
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
                const rankA = appHistory.mruRank(a.app);
                const rankB = appHistory.mruRank(b.app);
                if (rankA !== rankB) return rankA - rankB;
                return a.app.name.localeCompare(b.app.name);
            });
        } else {
            results.sort((a, b) => {
                const rankA = appHistory.mruRank(a.app);
                const rankB = appHistory.mruRank(b.app);
                if (rankA !== rankB) return rankA - rankB;
                return a.app.name.localeCompare(b.app.name);
            });
        }

        root.filteredApps = results.map(item => item.app);
        root.navigateToIndex(0, true);
    }

    function launchApp(app) {
        if (!app) return;
        appHistory.recordLaunch(app);
        root.closeRequested();
        app.execute();
    }

    function launchSelectedApp() {
        if (root.selectedIndex >= 0 && root.selectedIndex < root.filteredApps.length) {
            root.launchApp(root.filteredApps[root.selectedIndex]);
        }
    }

    Component.onCompleted: root.updateFilteredApps()

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        SearchBar {
            id: searchBar
            Layout.fillWidth: true
            placeholderText: "Search applications..."
            focused: root.isActive && root.isInsertMode

            onInsertModeEntered: root.insertModeRequested()
            onNormalModeRequested: root.normalModeRequested()
            onTextChanged: {
                root.searchText = text;
                root.updateFilteredApps();
            }
            onSubmitted: root.launchSelectedApp()
            onNavigationKeyPressed: (event) => {
                if (event.key === Qt.Key_Down) {
                    root.navigateToIndex(root.selectedIndex + 1, false);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Up) {
                    root.navigateToIndex(root.selectedIndex - 1, false);
                    event.accepted = true;
                }
            }
        }

        ListView {
            id: appsListView
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 4
            boundsBehavior: Flickable.StopAtBounds

            model: root.filteredApps

            NumberAnimation {
                id: scrollAnim
                target: appsListView
                property: "contentY"
                duration: root.halfDuration * 2
                easing.type: Easing.OutCubic
            }

            onFlickStarted: scrollAnim.stop()

            onContentYChanged: {
                if (root.isOpen && root.isActive && verticalIndicator.visible && !scrollAnim.running) {
                    verticalIndicator.y = root.indicatorYForIndex(root.selectedIndex);
                }
            }

            delegate: Rectangle {
                id: delegateItem
                width: appsListView.width
                height: root.rowHeight
                radius: 0

                readonly property bool isSelected: root.selectedIndex === index

                color: "transparent"
                border.width: 0

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 12
                    spacing: 10

                    Item {
                        Layout.preferredWidth: root.barWidth
                        Layout.preferredHeight: root.barHeight
                    }

                    Item {
                        Layout.preferredWidth: 30
                        Layout.preferredHeight: 30
                        Layout.alignment: Qt.AlignVCenter

                        IconImage {
                            anchors.fill: parent
                            source: Quickshell.iconPath(modelData.icon, "application-x-executable")
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 2

                        Text {
                            text: modelData.name || ""
                            font.family: "JetBrainsMono Nerd Font Propo"
                            font.pixelSize: 13
                            font.weight: delegateItem.isSelected ? Font.DemiBold : Font.Normal
                            color: delegateItem.isSelected ? Theme.fg : Theme.grey
                            elide: Text.ElideRight
                            Layout.fillWidth: true

                            Behavior on color {
                                ColorAnimation {
                                    duration: 120
                                }
                            }
                        }

                        Text {
                            text: modelData.genericName || modelData.comment || ""
                            font.family: "JetBrainsMono Nerd Font Propo"
                            font.pixelSize: 11
                            color: delegateItem.isSelected ? Theme.fg : Theme.grey
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                            visible: text !== ""

                            Behavior on color {
                                ColorAnimation {
                                    duration: 120
                                }
                            }
                        }
                    }
                }

                MouseArea {
                    id: delegateMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: root.navigateToIndex(index, false)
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
                        color: Theme.grey
                        Layout.alignment: Qt.AlignHCenter
                    }

                    Text {
                        text: "No applications found"
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 13
                        color: Theme.grey
                        Layout.alignment: Qt.AlignHCenter
                    }
                }
            }
        }
    }

    StretchIndicator {
        id: verticalIndicator
        orientation: "vertical"
        thickness: root.barWidth
        compactLength: root.barHeight
        stretchedLength: root.stretchedHeight
        halfDuration: root.halfDuration
        indicatorColor: Theme.fg
        x: root.indicatorX()
    }
}
