pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../common"

Singleton {
    id: root
    property var groups: []
    property bool pendingFresh: false

    function refresh(fresh) {
        if (proc.running) {
            if (fresh) pendingFresh = true
            return
        }
        var args = ["python3", Paths.local(Qt.resolvedUrl("usage.py"))]
        if (fresh) args.push("--fresh")
        proc.exec(args)
    }

    Process {
        id: proc
        stdout: StdioCollector { id: collector }
        onExited: (code, status) => {
            if (code == 0) {
                try { root.groups = JSON.parse(collector.text.trim()) }
                catch (e) { root.groups = [] }
            }
            if (root.pendingFresh) {
                root.pendingFresh = false
                root.refresh(true)
            }
        }
    }
    Component.onCompleted: refresh(false)
}
