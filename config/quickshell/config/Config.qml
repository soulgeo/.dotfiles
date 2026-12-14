pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property alias fps: adapter.fps

    FileView {
        id: configFile
        path: Qt.resolvedUrl("../config.json")
        watchChanges: true
        onFileChanged: reload()

        adapter: JsonAdapter {
            id: adapter

            property string fps: "60"
        }
    }
}
