import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import "../themes"

Rectangle {
    id: card

    required property var notification
    property bool isPopup: true
    property real createdAt: 0
    property int timeoutMs: 0
    property bool isClosing: false
    property real nowMs: Date.now()

    signal dismissRequested()
    signal expireRequested()
    signal actionInvoked(var action)
    signal replyFocusChanged(bool focused)

    readonly property bool isCritical: notification ? notification.urgency === NotificationUrgency.Critical : false
    readonly property bool isLow: notification ? notification.urgency === NotificationUrgency.Low : false
    readonly property bool isHovered: cardHover.hovered

    // Resolve an icon/image string from D-Bus notification hints into a valid QML source URL
    function resolveSource(raw: string): string {
        if (!raw) return "";
        const val = String(raw).trim();
        if (val === "") return "";
        if (val.startsWith("file://") || val.startsWith("image://") || val.startsWith("qrc:/")) {
            return val;
        }
        if (val.startsWith("/")) {
            return "file://" + val;
        }
        return Quickshell.iconPath(val, true) || "";
    }

    readonly property string resolvedImage: notification ? resolveSource(notification.image) : ""
    readonly property string resolvedAppIcon: notification ? resolveSource(notification.appIcon) : ""

    // Detect basic notification markup while protecting plain text containing '<' or '&'
    readonly property string rawBody: notification ? (notification.body || "") : ""
    readonly property bool hasMarkup: /<\s*\/?\s*(b|i|u|s|strong|em|br|a)(\s+[^>]*)?\s*\/?>/i.test(rawBody)
    readonly property string formattedBody: {
        if (!rawBody) return "";
        if (!hasMarkup) return rawBody;
        return rawBody
            .replace(/&(?!([a-zA-Z0-9]+|#[0-9]+|#x[0-9a-fA-F]+);)/g, "&amp;")
            .replace(/\r?\n/g, "<br/>");
    }

    readonly property var visibleActions: {
        if (!notification || !notification.actions) return [];
        const list = [];
        for (let i = 0; i < notification.actions.length; i++) {
            const act = notification.actions[i];
            if (!act) continue;
            const id = (act.identifier || "").toLowerCase();
            const label = (act.text || "").trim();
            if (id === "default" && (label === "" || label.toLowerCase() === "default")) {
                continue;
            }
            if (label !== "") {
                list.push(act);
            }
        }
        return list;
    }

    readonly property var defaultAction: {
        if (!notification || !notification.actions) return null;
        for (let i = 0; i < notification.actions.length; i++) {
            const act = notification.actions[i];
            if (act && (act.identifier || "").toLowerCase() === "default") {
                return act;
            }
        }
        return null;
    }

    readonly property string timeLabel: {
        if (card.createdAt <= 0) return "";
        const diffSec = Math.max(0, Math.floor((card.nowMs - card.createdAt) / 1000));
        if (diffSec < 45) return "now";
        const diffMin = Math.floor(diffSec / 60);
        if (diffMin < 60) return `${diffMin}m`;
        const diffHr = Math.floor(diffMin / 60);
        if (diffHr < 24) return `${diffHr}h`;
        return Qt.formatDateTime(new Date(card.createdAt), "MMM d");
    }

    // Timeout management with hover pause
    property real remainingMs: 0
    property real timerStartedAt: 0
    property real progressFraction: 1.0

    
    function resetTimer(): void {
        expireTimer.stop();
        progressAnim.stop();
        if (!card.isPopup || card.timeoutMs <= 0 || card.isClosing) {
            card.remainingMs = 0;
            card.progressFraction = 1.0;
            return;
        }
        card.remainingMs = card.timeoutMs;
        card.progressFraction = 1.0;
        if (!card.isHovered && !(replyInput && replyInput.activeFocus)) {
            startCountdown();
        }
    }

    function startCountdown(): void {
        if (!card.isPopup || card.remainingMs <= 0 || card.isClosing) return;
        card.timerStartedAt = Date.now();
        expireTimer.interval = Math.max(16, Math.round(card.remainingMs));
        expireTimer.restart();

        progressAnim.stop();
        progressAnim.from = card.progressFraction;
        progressAnim.to = 0.0;
        progressAnim.duration = Math.max(16, Math.round(card.remainingMs));
        progressAnim.start();
    }


    function pauseCountdown(): void {
        if (expireTimer.running) {
            const elapsed = Date.now() - card.timerStartedAt;
            card.remainingMs = Math.max(0, card.remainingMs - elapsed);
            expireTimer.stop();
        }
        if (progressAnim.running) {
            progressAnim.stop();
        }
    }

    onTimeoutMsChanged: resetTimer()
    onIsClosingChanged: {
        if (isClosing) {
            expireTimer.stop();
            progressAnim.stop();
        }
    }
    onIsHoveredChanged: {
        if (!card.isPopup || card.timeoutMs <= 0 || card.isClosing) return;
        if (isHovered || (replyInput && replyInput.activeFocus)) {
            pauseCountdown();
        } else {
            startCountdown();
        }
    }


    Component.onCompleted: resetTimer()

    Timer {
        id: expireTimer
        repeat: false
        onTriggered: {
            card.progressFraction = 0.0;
            card.expireRequested();
        }
    }

    NumberAnimation {
        id: progressAnim
        target: card
        property: "progressFraction"
        easing.type: Easing.Linear
    }

    readonly property int cardPadding: 12
    readonly property int borderOffset: card.isPopup ? 2 : 1
    readonly property int innerMargin: cardPadding + borderOffset

    implicitHeight: contentColumn.implicitHeight
        + card.innerMargin * 2
        + (progressTrack.visible ? progressTrack.height + 2 : 0)
    radius: 0

    color: card.isPopup ? Theme.bg : Theme.bg2
    border.width: card.isPopup ? 2 : 1
    border.color: {
        if (card.isCritical) return Theme.red;
        if (card.isPopup) return card.isLow ? Theme.grey : Theme.fg;
        return card.isHovered ? Theme.fg : Theme.accent_dim;
    }

    Behavior on border.color {
        ColorAnimation {
            duration: 120
        }
    }

    HoverHandler {
        id: cardHover
    }

    // Background click handler (invokes default action on left click, dismisses on right/middle click)
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: card.defaultAction ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: (mouse) => {
            if (mouse.button === Qt.RightButton || mouse.button === Qt.MiddleButton) {
                card.dismissRequested();
                return;
            }
            if (card.defaultAction) {
                card.actionInvoked(card.defaultAction);
            }
        }
    }

    ColumnLayout {
        id: contentColumn
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: card.innerMargin
        anchors.leftMargin: card.innerMargin
        anchors.rightMargin: card.innerMargin
        spacing: 8

        // Header: icon/urgency + app name + timestamp + close button
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Item {
                Layout.preferredWidth: 14
                Layout.preferredHeight: 14
                Layout.alignment: Qt.AlignVCenter

                IconImage {
                    anchors.fill: parent
                    visible: card.resolvedAppIcon !== ""
                    source: card.resolvedAppIcon
                }

                Text {
                    anchors.centerIn: parent
                    visible: card.resolvedAppIcon === ""
                    text: card.isCritical ? "󰀦" : (card.isLow ? "󰂜" : "󰂚")
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 13
                    color: card.isCritical ? Theme.red : (card.isLow ? Theme.grey : Theme.accent)
                }
            }

            Text {
                text: (card.notification && card.notification.appName) ? card.notification.appName : "Notification"
                font.family: "JetBrainsMono Nerd Font Propo"
                font.pixelSize: 11
                font.weight: Font.Medium
                color: card.isCritical ? Theme.red : Theme.grey
                elide: Text.ElideRight
                Layout.fillWidth: true
                verticalAlignment: Text.AlignVCenter
            }

            Text {
                visible: card.timeLabel !== ""
                text: card.timeLabel
                font.family: "JetBrainsMono Nerd Font Propo"
                font.pixelSize: 10
                color: Theme.grey
                verticalAlignment: Text.AlignVCenter
            }

            Item {
                Layout.preferredWidth: 20
                Layout.preferredHeight: 20
                Layout.alignment: Qt.AlignVCenter

                Text {
                    anchors.centerIn: parent
                    text: "󰅖"
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 13
                    color: closeMouse.containsMouse ? Theme.fg : Theme.grey

                    Behavior on color {
                        ColorAnimation {
                            duration: 120
                        }
                    }
                }

                MouseArea {
                    id: closeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: card.dismissRequested()
                }
            }
        }

        // Body row: optional notification image + summary & body text
        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Rectangle {
                id: mediaFrame
                readonly property bool hasImage: card.resolvedImage !== ""
                readonly property bool hasFallbackIcon: !hasImage && card.resolvedAppIcon !== ""
                visible: hasImage || hasFallbackIcon
                Layout.preferredWidth: hasImage ? 46 : 36
                Layout.preferredHeight: hasImage ? 46 : 36
                Layout.alignment: Qt.AlignTop
                color: card.isPopup ? Theme.bg2 : Theme.bg
                border.width: hasImage ? 1 : 0
                border.color: Theme.grey
                radius: 0
                clip: true

                Image {
                    anchors.fill: parent
                    anchors.margins: mediaFrame.hasImage ? 1 : 0
                    visible: mediaFrame.hasImage
                    source: card.resolvedImage
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    smooth: true
                }

                IconImage {
                    anchors.fill: parent
                    visible: mediaFrame.hasFallbackIcon
                    source: card.resolvedAppIcon
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredHeight: implicitHeight
                spacing: 4

                Text {
                    visible: text !== ""
                    text: card.notification ? (card.notification.summary || "") : ""
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    color: card.isCritical ? Theme.red : Theme.fg
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    Layout.preferredHeight: implicitHeight
                }

                Text {
                    visible: text !== ""
                    text: card.formattedBody
                    textFormat: card.hasMarkup ? Text.StyledText : Text.PlainText
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 12
                    color: Theme.fg
                    opacity: 0.85
                    wrapMode: Text.Wrap
                    maximumLineCount: card.isPopup ? 8 : 16
                    elide: Text.ElideRight
                    linkColor: Theme.accent
                    Layout.fillWidth: true
                    Layout.preferredHeight: implicitHeight

                    onLinkActivated: (link) => {
                        Qt.openUrlExternally(link);
                    }
                }
            }
        }

        // Inline reply input when supported by the notification
        Rectangle {
            id: replyBox
            visible: card.notification ? card.notification.hasInlineReply : false
            Layout.fillWidth: true
            Layout.preferredHeight: 32
            radius: 0
            color: card.isPopup ? Theme.bg2 : Theme.bg
            border.width: 1
            border.color: replyInput.activeFocus ? Theme.accent : Theme.grey

            Behavior on border.color {
                ColorAnimation {
                    duration: 120
                }
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 6
                spacing: 6

                TextInput {
                    id: replyInput
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    color: Theme.fg
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 12
                    clip: true
                    selectByMouse: true
                    selectionColor: Theme.accent_dim
                    selectedTextColor: Theme.fg

                    Text {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        text: (card.notification && card.notification.inlineReplyPlaceholder)
                            ? card.notification.inlineReplyPlaceholder
                            : "Reply..."
                        color: Theme.grey
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 12
                        elide: Text.ElideRight
                        visible: !replyInput.text && !replyInput.inputMethodComposing
                    }

                    onActiveFocusChanged: {
                        card.replyFocusChanged(activeFocus);
                        if (!card.isPopup || card.timeoutMs <= 0 || card.isClosing) return;
                        if (activeFocus) {
                            card.pauseCountdown();
                        } else if (!card.isHovered) {
                            card.startCountdown();
                        }
                    }

                    Keys.onEscapePressed: (event) => {
                        replyInput.focus = false;
                        event.accepted = true;
                    }

                    Keys.onReturnPressed: (event) => {
                        sendReply();
                        event.accepted = true;
                    }

                    Keys.onEnterPressed: (event) => {
                        sendReply();
                        event.accepted = true;
                    }

                    function sendReply(): void {
                        const msg = replyInput.text;
                        if (!msg || msg.trim() === "" || !card.notification) return;
                        card.notification.sendInlineReply(msg);
                        replyInput.text = "";
                        replyInput.focus = false;
                        if (card.isPopup && !card.notification.resident) {
                            card.dismissRequested();
                        }
                    }
                }

                Rectangle {
                    Layout.preferredWidth: 22
                    Layout.preferredHeight: 22
                    Layout.alignment: Qt.AlignVCenter
                    color: "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "󰒊"
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 13
                        color: replyInput.text.trim() !== ""
                            ? (sendMouse.containsMouse ? Theme.accent : Theme.fg)
                            : Theme.grey

                        Behavior on color {
                            ColorAnimation {
                                duration: 120
                            }
                        }
                    }

                    MouseArea {
                        id: sendMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: replyInput.sendReply()
                    }
                }
            }
        }

        // Action buttons row
        Flow {
            visible: card.visibleActions.length > 0
            Layout.fillWidth: true
            Layout.preferredHeight: implicitHeight
            spacing: 6

            Repeater {
                model: card.visibleActions

                delegate: Rectangle {
                    required property var modelData

                    width: Math.min(contentColumn.width, actionText.implicitWidth + 18)
                    height: 26
                    radius: 0
                    color: actionMouse.containsMouse ? Theme.accent_dim : (card.isPopup ? Theme.bg2 : Theme.bg)
                    border.width: 1
                    border.color: actionMouse.containsMouse ? Theme.accent : Theme.grey

                    Behavior on color {
                        ColorAnimation {
                            duration: 120
                        }
                    }

                    Behavior on border.color {
                        ColorAnimation {
                            duration: 120
                        }
                    }

                    Text {
                        id: actionText
                        anchors.centerIn: parent
                        width: Math.min(implicitWidth, contentColumn.width - 18)
                        text: modelData.text || ""
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        color: Theme.fg
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignHCenter
                    }

                    MouseArea {
                        id: actionMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: card.actionInvoked(modelData)
                    }
                }
            }
        }
    }

    // Bottom timeout progress indicator (popup mode only)
    Rectangle {
        id: progressTrack
        visible: card.isPopup && card.timeoutMs > 0
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: card.borderOffset
        anchors.rightMargin: card.borderOffset
        anchors.bottomMargin: card.borderOffset
        height: 2
        color: Theme.bg2

        Rectangle {
            anchors.fill: parent
            color: card.isCritical ? Theme.red : Theme.accent
            transform: Scale {
                origin.x: 0
                origin.y: 0
                xScale: Math.max(0, Math.min(1, card.progressFraction))
            }
        }
    }
}
