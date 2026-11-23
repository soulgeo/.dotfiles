import QtQuick
import QtQuick.Layouts
import "../common"

BaseOverlay {
    id: root

    cardWidth: 300
    cardHeight: 380

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 24

        BrightnessSection {
            Layout.fillWidth: true
        }

        VolumeSection {
            Layout.fillWidth: true
        }

        Item { Layout.fillHeight: true }
    }
}
