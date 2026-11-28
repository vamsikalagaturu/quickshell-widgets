pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
    id: root
    readonly property string backlight: "intel_backlight"
    // Nix-installed; quickshell's PATH has no ~/.nix-profile/bin.
    readonly property string hyprmoncfg: Quickshell.env("HOME") + "/.nix-profile/bin/hyprmoncfg"
    property var monitors: []
    property string activeProfile: ""
    property string recommendedProfile: ""
    property bool daemonRunning: false
    property real brightness: -1

    function refresh() {
        if (!monitorProc.running) monitorProc.running = true
        if (!statusProc.running) statusProc.running = true
        refreshBrightness()
    }
    function refreshBrightness() { if (!brightnessProc.running) brightnessProc.running = true }
    function setBrightness(level) {
        var pct = Math.max(1, Math.min(100, Math.round(level * 100)))
        brightness = pct / 100
        Quickshell.execDetached(["brightnessctl", "-q", "-d", backlight, "set", pct + "%"])
    }
    function openArranger() {
        Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.exec_cmd(\"ghostty -e " + hyprmoncfg + " tui\")"])
    }

    Process {
        id: monitorProc
        command: ["hyprctl", "monitors", "all", "-j"]
        stdout: StdioCollector { onStreamFinished: { try { root.monitors = JSON.parse(text) } catch (e) {} } }
    }
    Process {
        id: statusProc
        command: [root.hyprmoncfg, "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                for (var line of text.split("\n")) {
                    var m = line.match(/^\s*([^:]+):\s*(.*)$/)
                    if (!m) continue
                    if (m[1] === "Active profile") root.activeProfile = m[2]
                    else if (m[1] === "Recommended profile") root.recommendedProfile = m[2]
                    else if (m[1] === "Daemon") root.daemonRunning = m[2].trim() === "running"
                }
            }
        }
    }
    Process {
        id: brightnessProc
        command: ["brightnessctl", "-m", "-d", root.backlight]
        stdout: StdioCollector {
            onStreamFinished: {
                var p = text.trim().split(",")
                if (p.length >= 5 && Number(p[4]) > 0) root.brightness = Number(p[2]) / Number(p[4])
            }
        }
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (["monitoradded", "monitoraddedv2", "monitorremoved", "monitorremovedv2", "configreloaded"].indexOf(event.name) >= 0)
                root.refresh()
        }
    }
    Component.onCompleted: refresh()
}
