import QtQuick
import Quickshell
import Quickshell.Wayland
import "../themes"

PanelWindow {
    id: root

    // --- State Properties ---
    property bool isOpen: false
    signal closeRequested()
    signal keyPressed(var event)

    onIsOpenChanged: {
        if (isOpen) {
            closingAnimActive = false
            card.forceActiveFocus()
        } else if (effectiveAnimation !== "none" && animationDuration > 0) {
            closingAnimActive = true
        }
    }

    // Tracks exit animation so PanelWindow stays visible until animation finishes
    property bool closingAnimActive: false
    visible: isOpen || closingAnimActive

    // --- Window Configuration ---
    property int barHeight: 36
    property bool excludeBar: true

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    margins {
        top: root.excludeBar ? root.barHeight : 0
        bottom: 0
        left: 0
        right: 0
    }

    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: isOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    color: "transparent"

    // --- Overlay / Backdrop Customization ---
    property color backdropColor: "transparent"

    // --- Card Dimensions & Appearance ---
    property real cardWidth: 300
    property real cardHeight: 380
    property color cardColor: Theme.bg
    property real cardRadius: 0
    property color cardBorderColor: Theme.fg
    property real cardBorderWidth: 2
    property real cardPadding: 0

    // --- Card Margins ---
    property real cardMarginTop: 10
    property real cardMarginBottom: 10
    property real cardMarginLeft: 10
    property real cardMarginRight: 10

    // --- Positioning & Alignment ---
    // Supports: "top-right" (default), "top-left", "top-center", "center",
    //           "bottom-right", "bottom-left", "bottom-center"
    property string alignment: "top-right"

    // --- Animation Customization ---
    // Supports: "auto" (default: infers from alignment), "right", "left", "top", "bottom", "fade", "none"
    property string slideDirection: "auto"
    property int animationDuration: 220
    property int animationEasing: Easing.OutCubic

    // Resolve slide/fade direction based on alignment if set to "auto"
    readonly property string effectiveAnimation: {
        if (slideDirection !== "auto") return slideDirection;
        if (alignment === "top-right" || alignment === "bottom-right") return "right";
        if (alignment === "top-left" || alignment === "bottom-left") return "left";
        if (alignment === "top-center") return "top";
        if (alignment === "bottom-center") return "bottom";
        if (alignment === "center") return "fade";
        return "right";
    }

    // Offset positions when closed
    readonly property real closedX: {
        if (effectiveAnimation === "right") return card.width + cardMarginRight + 20;
        if (effectiveAnimation === "left") return -(card.width + cardMarginLeft + 20);
        return 0;
    }

    readonly property real closedY: {
        if (effectiveAnimation === "top") return -(card.height + cardMarginTop + 20);
        if (effectiveAnimation === "bottom") return card.height + cardMarginBottom + 20;
        return 0;
    }

    // Direct access to the card item if callers need custom adjustments
    property alias card: card

    // Default property alias so any child items placed inside BaseOverlay go directly into contentContainer
    default property alias content: contentContainer.data

    // --- Fullscreen Backdrop ---
    Rectangle {
        id: backdrop
        anchors.fill: parent
        color: root.backdropColor
        opacity: root.isOpen ? 1.0 : 0.0

        Behavior on opacity {
            enabled: root.backdropColor !== "transparent"
            NumberAnimation {
                duration: root.animationDuration
                easing.type: root.animationEasing
            }
        }

        MouseArea {
            anchors.fill: parent
            enabled: root.isOpen
            onClicked: root.closeRequested()
        }
    }

    // --- Card Container ---
    Rectangle {
        id: card

        width: root.cardWidth
        height: root.cardHeight
        color: root.cardColor
        radius: root.cardRadius
        border.color: root.cardBorderColor
        border.width: root.cardBorderWidth

        // Dynamic Anchors based on alignment
        anchors.top: root.alignment.indexOf("top") !== -1 ? parent.top : undefined
        anchors.bottom: root.alignment.indexOf("bottom") !== -1 ? parent.bottom : undefined
        anchors.left: root.alignment.indexOf("left") !== -1 ? parent.left : undefined
        anchors.right: root.alignment.indexOf("right") !== -1 ? parent.right : undefined
        anchors.horizontalCenter: (root.alignment.indexOf("center") !== -1 && root.alignment !== "center") ? parent.horizontalCenter : undefined
        anchors.centerIn: root.alignment === "center" ? parent : undefined

        anchors.topMargin: root.cardMarginTop
        anchors.bottomMargin: root.cardMarginBottom
        anchors.leftMargin: root.cardMarginLeft
        anchors.rightMargin: root.cardMarginRight

        // Keyboard navigation and escape to dismiss
        focus: root.isOpen
        Keys.priority: Keys.AfterItem
        Keys.onEscapePressed: (event) => {
            root.closeRequested()
            event.accepted = true
        }
        Keys.onPressed: (event) => {
            root.keyPressed(event)
        }

        // Opacity animation (active when effectiveAnimation is "fade")
        opacity: {
            if (root.effectiveAnimation === "fade") {
                return root.isOpen ? 1.0 : 0.0;
            }
            return 1.0;
        }

        Behavior on opacity {
            enabled: root.visible && root.effectiveAnimation === "fade"
            NumberAnimation {
                duration: root.animationDuration
                easing.type: root.animationEasing
                onRunningChanged: {
                    if (!running && !root.isOpen) {
                        root.closingAnimActive = false
                    }
                }
            }
        }

        // Translation animation (active when effectiveAnimation is right/left/top/bottom)
        transform: Translate {
            id: cardTranslate
            x: root.isOpen ? 0 : root.closedX
            y: root.isOpen ? 0 : root.closedY

            Behavior on x {
                enabled: root.visible && (root.effectiveAnimation === "right" || root.effectiveAnimation === "left")
                NumberAnimation {
                    duration: root.animationDuration
                    easing.type: root.animationEasing
                    onRunningChanged: {
                        if (!running && !root.isOpen) {
                            root.closingAnimActive = false
                        }
                    }
                }
            }

            Behavior on y {
                enabled: root.visible && (root.effectiveAnimation === "top" || root.effectiveAnimation === "bottom")
                NumberAnimation {
                    duration: root.animationDuration
                    easing.type: root.animationEasing
                    onRunningChanged: {
                        if (!running && !root.isOpen) {
                            root.closingAnimActive = false
                        }
                    }
                }
            }
        }

        // Click eater: prevents clicks on card background from triggering backdrop click
        MouseArea {
            anchors.fill: parent
        }

        // Container holding the user's content
        Item {
            id: contentContainer
            anchors.fill: parent
            anchors.margins: root.cardPadding
        }
    }
}
