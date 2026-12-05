import QtQuick
import QtQuick.Layouts
import "../common"

BaseOverlay {
    id: root

    cardWidth: 300
    cardHeight: contentLayout.implicitHeight + contentLayout.anchors.margins * 2

    onIsOpenChanged: {
        if (!isOpen) {
            audioOutputPicker.expanded = false
        }
    }

    ColumnLayout {
        id: contentLayout
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 20
        spacing: 24

        BrightnessSection {
            Layout.fillWidth: true
        }

        VolumeSection {
            Layout.fillWidth: true
        }

        AudioOutputPicker {
            id: audioOutputPicker
            Layout.fillWidth: true
        }
    }
}
