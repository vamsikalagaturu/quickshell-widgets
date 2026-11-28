pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Lucide SVGs (common/icons, ISC licence) stroke with currentColor, which Qt's SVG
// renderer cannot take from QML: substitute the colour into the source instead.
Singleton {
    id: root
    property var cache: ({})

    Component { id: reader; FileView { blockLoading: true } }

    function svg(name) {
        if (!(name in cache)) {
            var file = reader.createObject(root, { path: Paths.local(Qt.resolvedUrl("icons/" + name + ".svg")) })
            cache[name] = file.text()
            file.destroy()
        }
        return cache[name]
    }

    function source(name, color) {
        var text = name ? svg(name) : ""
        if (!text) return ""
        var c = Qt.color(color)
        var hex = "#" + [c.r, c.g, c.b].map(v => ("0" + Math.round(v * 255).toString(16)).slice(-2)).join("")
        return "data:image/svg+xml;utf8," + encodeURIComponent(text.replace(/currentColor/g, hex))
    }
}
