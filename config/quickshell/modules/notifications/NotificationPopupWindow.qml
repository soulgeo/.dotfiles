import QtQuick
import Quickshell
import Quickshell.Wayland

// Floating toast popups inside a fixed-size, input-masked PanelWindow
// so animations run purely as GPU transforms with zero Wayland surface resizes.
PanelWindow {
    id: popupWindow

    required property var popupModel
    required property var notificationsById
    required property bool centerOpen
    required property bool hasFocusedReply

    signal closeRequested(int notifId, string mode)
    signal finalizeCloseRequested(int notifId, string mode)
    signal actionInvoked(int notifId, var action)
    signal replyFocusChanged(int notifId, bool focused)

    anchors.top: true
    anchors.bottom: true
    anchors.right: true
    margins.top: 46
    margins.bottom: 10
    margins.right: 0

    implicitWidth: 390
    visible: !popupWindow.centerOpen && popupWindow.popupModel.count > 0
    color: "transparent"

    Item {
        id: popupMaskTarget
        x: popupList.x
        y: popupList.y
        width: popupList.width
        height: Math.max(0, popupList.contentHeight)
    }

    mask: Region {
        item: popupMaskTarget
    }

    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: popupWindow.hasFocusedReply ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    ListView {
        id: popupList
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        anchors.rightMargin: 10
        width: 380
        spacing: 10
        interactive: false
        clip: false
        boundsBehavior: Flickable.StopAtBounds
        model: popupWindow.popupModel

        displaced: Transition {
            NumberAnimation {
                property: "y"
                duration: 180
                easing.type: Easing.OutCubic
            }
        }

        delegate: Item {
            id: popupSlot
            required property int notifId
            required property int timeoutMs
            required property real createdAt
            required property bool isClosing
            required property string closeMode

            property bool entered: false
            readonly property bool showing: entered && !isClosing

            width: popupList.width
            height: popupCard.implicitHeight

            onIsClosingChanged: {
                if (isClosing && !entered) {
                    Qt.callLater(() => popupWindow.finalizeCloseRequested(popupSlot.notifId, popupSlot.closeMode));
                }
            }

            Component.onCompleted: {
                Qt.callLater(() => {
                    if (!popupSlot.isClosing) {
                        popupSlot.entered = true;
                    }
                });
            }

            NotificationCard {
                id: popupCard
                width: parent.width
                notification: popupWindow.notificationsById[popupSlot.notifId] ?? null
                isPopup: true
                createdAt: popupSlot.createdAt
                timeoutMs: popupSlot.timeoutMs
                isClosing: popupSlot.isClosing
                visible: notification !== null

                opacity: popupSlot.showing ? 1.0 : 0.0
                transform: Translate {
                    x: popupSlot.showing ? 0 : (popupCard.width + 24)
                    Behavior on x {
                        NumberAnimation {
                            duration: 200
                            easing.type: Easing.OutCubic
                            onRunningChanged: {
                                if (!running && popupSlot.isClosing) {
                                    popupWindow.finalizeCloseRequested(popupSlot.notifId, popupSlot.closeMode);
                                }
                            }
                        }
                    }
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: 180
                        easing.type: Easing.OutCubic
                    }
                }

                onDismissRequested: popupWindow.closeRequested(popupSlot.notifId, "dismiss")
                onExpireRequested: popupWindow.closeRequested(popupSlot.notifId, "expire")
                onActionInvoked: (action) => popupWindow.actionInvoked(popupSlot.notifId, action)
                onReplyFocusChanged: (focused) => popupWindow.replyFocusChanged(popupSlot.notifId, focused)
            }
        }
    }
}
