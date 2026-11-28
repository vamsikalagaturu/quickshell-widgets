pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    // Nord (nordtheme.com) Polar Night: nord0 bg, nord1 elevated, nord2 selection, nord3 lines
    readonly property color bg: "#2e3440"
    readonly property color surface: "#3b4252"
    readonly property color surfaceAlt: "#434c5e"
    readonly property color line: "#4c566a"
    readonly property color text: "#eceff4"
    readonly property color dim: "#d8dee9"
    // between nord3 and nord4: secondary text that stays readable on bg (~5:1)
    readonly property color muted: "#a0a8b6"
    readonly property color accent: "#88c0d0"
    readonly property color accentDim: "#5e81ac"
    readonly property color ok: "#a3be8c"
    readonly property color warn: "#ebcb8b"
    readonly property color danger: "#bf616a"
    readonly property color info: "#81a1c1"

    // Whichever JetBrainsMono Nerd Font variant is installed: plain "monospace"
    // only borrows the icon glyphs from some other font, small and off-size.
    readonly property string mono: ["JetBrainsMono Nerd Font Mono", "JetBrainsMono Nerd Font"]
        .find(f => Qt.fontFamilies().indexOf(f) !== -1) || "monospace"

    // Single scaling knob. Every font size / row height / margin / radius in
    // the widget routes through s(px). Set from the panel's Appearance section,
    // stored in ~/.config/quickshell/appearance.json; 1.5 when unset.
    readonly property real scale: fileScale > 0 ? fileScale : 1.5
    function s(px) { return Math.round(px * scale) }

    property real fileScale: 0
    function parseScale(text) { try { var v = Number(JSON.parse(text).scale); return v >= 0.5 && v <= 3 ? v : 0 } catch (e) { return 0 } }
    function setScale(value) { fileScale = value; settingsFile.setText(JSON.stringify({ scale: value }, null, 2) + "\n") }
    // blockLoading + the read in onCompleted give widgets the stored scale on
    // their first layout; an async load would resize everything just after start.
    FileView {
        id: settingsFile
        path: Quickshell.env("HOME") + "/.config/quickshell/appearance.json"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.fileScale = root.parseScale(text())
    }
    Component.onCompleted: fileScale = parseScale(settingsFile.text())
}
