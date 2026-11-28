pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    readonly property string dir: Quickshell.env("HOME") + "/Pictures/wallpapers"
    property var files: []
    property var outputs: []
    property var currentPaths: []
    readonly property string currentPath: currentPaths.length ? currentPaths[0] : ""
    readonly property string outputSummary: outputs.length ? outputs.join(", ") : "No outputs detected"

    function nameOf(path) { return path.substring(path.lastIndexOf("/") + 1) }

    // freedesktop Thumbnail Managing Standard: <cache>/thumbnails/<flavor>/<md5 of file URI>.png
    readonly property string thumbDir: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/thumbnails/x-large"
    function uriOf(path) { return "file://" + encodeURI(path).replace(/#/g, "%23").replace(/\?/g, "%3F") }
    function thumbFor(path) { return thumbDir + "/" + Qt.md5(uriOf(path)) + ".png" }
    function mimeOf(path) {
        var ext = path.substring(path.lastIndexOf(".") + 1).toLowerCase()
        return ext === "png" ? "image/png" : ext === "webp" ? "image/webp" : ext === "gif" ? "image/gif" : "image/jpeg"
    }
    property var pendingThumbs: []
    function requestThumb(path) {
        if (pendingThumbs.indexOf(path) < 0) pendingThumbs = pendingThumbs.concat([path])
        thumbBatch.restart()
    }
    Timer {
        id: thumbBatch
        interval: 300
        onTriggered: {
            if (!root.pendingThumbs.length || thumbQueue.running) return
            var paths = root.pendingThumbs
            root.pendingThumbs = []
            thumbQueue.exec(["gdbus", "call", "--session",
                "--dest", "org.freedesktop.thumbnails.Thumbnailer1",
                "--object-path", "/org/freedesktop/thumbnails/Thumbnailer1",
                "--method", "org.freedesktop.thumbnails.Thumbnailer1.Queue",
                JSON.stringify(paths.map(root.uriOf)), JSON.stringify(paths.map(root.mimeOf)), "x-large", "default", "0"])
        }
    }
    Process { id: thumbQueue; onExited: if (root.pendingThumbs.length) thumbBatch.restart() }
    function refresh() {
        if (!lister.running) lister.exec(["find", "-L", dir, "-type", "f", "-iregex", ".*\\.\\(jpe?g\\|png\\|webp\\|gif\\)$"])
        refreshCurrent()
    }
    function refreshCurrent() { if (!queryProcess.running) queryProcess.exec(["swww", "query"]) }
    function apply(path) {
        if (!path) return
        setter.exec(["swww", "img", path, "--transition-type", "any", "--transition-fps", "60",
                     "--transition-duration", "2", "--transition-bezier", ".43,1.19,1,.4"])
    }

    Process {
        id: lister
        stdout: StdioCollector { id: listed }
        onExited: root.files = listed.text.split("\n").filter(l => l !== "").sort((a, b) => root.nameOf(a).localeCompare(root.nameOf(b)))
    }
    Process {
        id: queryProcess
        stdout: StdioCollector { id: queried }
        onExited: {
            var names = [], paths = []
            for (var line of queried.text.split("\n")) {
                var match = line.match(/^\s*:?\s*(.+?):\s+.*currently displaying:\s+image:\s+(.+)$/)
                if (match) { names.push(match[1]); paths.push(match[2]) }
            }
            root.outputs = names
            root.currentPaths = paths
        }
    }
    Process { id: setter; onExited: root.refreshCurrent() }
    Component.onCompleted: refresh()
}
