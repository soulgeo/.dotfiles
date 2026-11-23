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
        spacing: 16

        // Volume Section
        VolumeSection {
            Layout.fillWidth: true
        }

        Item { Layout.fillHeight: true }
    }
}
