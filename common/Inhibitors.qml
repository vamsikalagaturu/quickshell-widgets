pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Both are the same trick: a systemd-inhibit process held open for as
// long as the toggle is on. Releasing (running: false) drops the lock
// immediately, so there is no separate "off" command.
//
// --what=idle is what stops the screen going away: hypridle's listeners
// (notify at 9min, loginctl lock-session at 10min) honour logind idle
// inhibitors unless general:ignore_systemd_inhibit is set, and it isn't.
//
// The two --who strings must not be prefixes of each other -- the check
// below is a substring match on `systemd-inhibit --list`.
Singleton {
    id: root
    property bool lidAwake: false
    property bool idleAwake: false
    readonly property string lidWho: "quickshell-powermenu-lid"
    readonly property string idleWho: "quickshell-powermenu-idle"

    function setLidAwake(on) {
        lidAwake = on
        lidProc.running = false
        if (!on) return
        lidProc.command = ["systemd-inhibit",
            "--what=handle-lid-switch", "--who=" + lidWho,
            "--why=stay awake with lid closed", "--mode=block",
            "sleep", "infinity"]
        lidProc.running = true
    }

    function setIdleAwake(on) {
        idleAwake = on
        idleProc.running = false
        if (!on) return
        idleProc.command = ["systemd-inhibit",
            "--what=idle", "--who=" + idleWho,
            "--why=keep the screen on", "--mode=block",
            "sleep", "infinity"]
        idleProc.running = true
    }

    // Re-derive state instead of persisting it: the shell outlives
    // lock/suspend/reboot cycles, but re-checking is one cheap call and
    // survives a `hyprctl reload` or manual `pkill systemd-inhibit` too.
    function refresh() { if (!checkProc.running) checkProc.running = true }

    Process { id: lidProc }
    Process { id: idleProc }
    Process {
        id: checkProc
        command: ["systemd-inhibit", "--list", "--no-pager"]
        stdout: StdioCollector { id: checkOut }
        onExited: code => {
            var t = code === 0 ? checkOut.text : ""
            root.lidAwake = t.indexOf(root.lidWho) !== -1
            root.idleAwake = t.indexOf(root.idleWho) !== -1
        }
    }
    Component.onCompleted: refresh()
}
