import QtQuick
import QtQuick.Layouts
import "../../components"

BaseOverlay {
    id: root

    cardWidth: 460
    cardHeight: 470
    alignment: "top-left"
    slideDirection: "left"

    property int activeTab: 0
    readonly property var tabsModel: [
        { icon: "󰀻", label: "Apps" },
        { icon: "󰏘", label: "Themes" },
        { icon: "󰸉", label: "Wallpapers" }
    ]

    property bool isInsertMode: false

    function activeTabItem() {
        const tabs = [appsTab, themesTab, wallpaperTab];
        return (root.activeTab >= 0 && root.activeTab < tabs.length) ? tabs[root.activeTab] : null;
    }

    function syncTabIndicator(snap) {
        tabRail.syncIndicator(snap);
    }

    function syncIndicator(snap) {
        appsTab.syncIndicator(snap);
    }

    function switchTab(idx) {
        if (idx < 0 || idx >= root.tabsModel.length) return;

        if (root.isInsertMode) {
            root.enterNormalMode();
        }

        root.activeTab = idx;
        syncTabIndicator(false);

        if (idx === 0) {
            Qt.callLater(() => appsTab.syncIndicator(true));
        } else {
            appsTab.hideIndicator();
        }

        if (idx === 1) {
            themesTab.onActivated();
        }
    }

    function enterInsertMode() {
        const tab = activeTabItem();
        if (tab && tab.supportsInsertMode) {
            root.isInsertMode = true;
            tab.focusSearch();
        }
    }

    function enterNormalMode() {
        root.isInsertMode = false;
        root.card.forceActiveFocus();
    }

    // Normal Mode Key Handling
    onKeyPressed: (event) => {
        if (root.isInsertMode) return;

        if (event.key === Qt.Key_Q) {
            root.closeRequested();
            event.accepted = true;
            return;
        }

        // Tab Switching Shortcuts (Tab / Shift+Tab, or 1/2/3)
        if (event.key === Qt.Key_Tab) {
            root.switchTab((root.activeTab + 1) % root.tabsModel.length);
            event.accepted = true;
            return;
        } else if (event.key === Qt.Key_Backtab) {
            root.switchTab((root.activeTab - 1 + root.tabsModel.length) % root.tabsModel.length);
            event.accepted = true;
            return;
        } else if (event.key === Qt.Key_1) {
            root.switchTab(0);
            event.accepted = true;
            return;
        } else if (event.key === Qt.Key_2) {
            root.switchTab(1);
            event.accepted = true;
            return;
        } else if (event.key === Qt.Key_3) {
            root.switchTab(2);
            event.accepted = true;
            return;
        }

        const tab = activeTabItem();
        if (!tab) return;

        if (event.key === Qt.Key_I && tab.supportsInsertMode) {
            root.enterInsertMode();
            event.accepted = true;
            return;
        }

        tab.handleNormalKey(event);
    }

    onIsOpenChanged: {
        if (isOpen) {
            appsTab.reset();
            themesTab.reset();
            wallpaperTab.reset();
            root.enterNormalMode();
            Qt.callLater(() => {
                root.syncTabIndicator(true);
                if (root.activeTab === 0) {
                    appsTab.navigateToIndex(0, true);
                } else {
                    appsTab.hideIndicator();
                }
            });
        } else {
            appsTab.onClosed();
            themesTab.onClosed();
            wallpaperTab.onClosed();
            tabRail.hideIndicator();
        }
    }

    RowLayout {
        id: rootRow
        anchors.fill: parent
        spacing: 0

        LauncherTabRail {
            id: tabRail
            Layout.preferredWidth: 46
            Layout.fillHeight: true
            tabsModel: root.tabsModel
            activeTab: root.activeTab
            isOpen: root.isOpen
            onTabSelected: (idx) => root.switchTab(idx)
        }

        StackLayout {
            id: contentArea
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: 14
            currentIndex: root.activeTab

            AppLauncherTab {
                id: appsTab
                isOpen: root.isOpen
                isActive: root.activeTab === 0
                isInsertMode: root.isInsertMode
                onInsertModeRequested: root.isInsertMode = true
                onNormalModeRequested: root.enterNormalMode()
                onCloseRequested: root.closeRequested()
            }

            ThemeSwitcherTab {
                id: themesTab
                isActive: root.activeTab === 1
                isInsertMode: root.isInsertMode
                onInsertModeRequested: root.isInsertMode = true
                onNormalModeRequested: root.enterNormalMode()
            }

            WallpaperTab {
                id: wallpaperTab
            }
        }
    }
}
