import QtQuick
import Quickshell.Services.UPower
import "../../common"
import "../ui" as UI
import "../services/connectivity" as Conn
import "../services/volume" as Volume
import "../services/displays" as Displays
import "../services/notifications" as Notifications
import "../../usage" as Usage
import "../services/github" as GitHub

UI.SectionPage {
    sectionName: "Overview"
    onVisibleChanged: if (visible) { Displays.DisplaysService.refreshBrightness(); Inhibitors.refresh() }

    function audioRow(node, kind) {
        var s = Volume.VolumeService
        if (!node || !node.audio) return null
        return { id: kind, icon: kind === "sink" ? "volume-2" : "mic",
            title: s.label(node), sub: kind === "sink" ? "Output" : "Input",
            trail: "slider", level: node.audio.volume, active: true,
            setLevel: v => s.setVolume({ node: node }, v), adjust: d => s.adjustNode(node, d * 0.05) }
    }
    function usageStat(name) {
        var group = Usage.UsageService.groups.find(g => String(g.title).toLowerCase() === name.toLowerCase())
        var row = group && group.rows.length ? group.rows[0] : null
        return { icon: "gauge", label: name, value: row ? row.pct + "%" : "—",
            sub: row ? row.label + (row.reset ? " · resets " + row.reset : "") : "No usage data",
            level: row ? row.pct / 100 : 0 }
    }
    blocks: {
        var c = Conn.ConnectivityService, s = Volume.VolumeService, gh = GitHub.GithubService
        var output = s.sinks.find(n => s.isDefault({ kind: "sink", node: n }))
        var input = s.sources.find(n => s.isDefault({ kind: "source", node: n }))
        var bt = c.devices.find(d => d.connected)
        var player = s.players.find(p => p.isPlaying) || s.players[0]
        var d = Displays.DisplaysService, n = Notifications.NotificationsService
        var rows = [audioRow(output, "sink"), audioRow(input, "source")].filter(Boolean)
        if (d.brightness >= 0)
            rows.push({ id: "brightness", icon: "sun", title: "Brightness", sub: "Built-in display", trail: "slider", level: d.brightness,
                        setLevel: v => d.setBrightness(v), adjust: x => d.setBrightness(d.brightness + x * 0.05) })
        var profiles = PowerProfiles.hasPerformanceProfile
            ? [PowerProfile.PowerSaver, PowerProfile.Balanced, PowerProfile.Performance] : [PowerProfile.PowerSaver, PowerProfile.Balanced]
        var profileNames = ["Power saver", "Balanced", "Performance"]
        var profileIcons = ["leaf", "scale", "rocket"]
        var blocks = [
            { type: "tiles", items: [
                { icon: "wifi", label: "Wi-Fi", sub: c.connectedNet ? c.connectedNet.name : c.wifiEnabled ? "On" : "Off", on: c.wifiEnabled, activate: () => c.toggleWifi() },
                { icon: "bluetooth", label: "Bluetooth",
                  sub: bt ? (bt.name || bt.deviceName || bt.address) + (bt.batteryAvailable ? " · " + Math.round(bt.battery * 100) + "%" : "")
                          : c.adapter && c.adapter.enabled ? "On" : "Off", on: !!(c.adapter && c.adapter.enabled), activate: () => c.toggleBluetooth() },
                { icon: input && input.audio && input.audio.muted ? "mic-off" : "mic", label: "Microphone", sub: input && input.audio ? (input.audio.muted ? "Muted" : s.label(input)) : "Unavailable", on: !!(input && input.audio && !input.audio.muted), activate: () => s.toggleNode(input) }
            ] },
            { type: "tiles", items: [
                { icon: n.dnd ? "bell-off" : "bell", label: "Do not disturb", sub: n.dnd ? "On" : "Off", on: n.dnd, activate: () => n.setDnd(!n.dnd) },
                { icon: "coffee", label: "Keep screen on", sub: Inhibitors.idleAwake ? "On" : "Off", on: Inhibitors.idleAwake, activate: () => Inhibitors.setIdleAwake(!Inhibitors.idleAwake) },
                { icon: profileIcons[PowerProfiles.profile] || "scale", label: "Power profile", sub: profileNames[PowerProfiles.profile] || "", on: PowerProfiles.profile !== PowerProfile.Balanced,
                  activate: () => { var i = profiles.indexOf(PowerProfiles.profile); PowerProfiles.profile = profiles[(i + 1) % profiles.length] } }
            ] },
            { type: "group", title: "Levels", rows: rows }
        ]
        if (player) blocks.push({ type: "group", title: "Now playing", rows: [{
            id: player.dbusName, icon: "music", title: s.playerLabel(player), sub: player.identity,
            trail: "buttons", buttons: [{ icon: "skip-back", action: "previous" },
                { icon: player.isPlaying ? "pause" : "play", action: "play" },
                { icon: "skip-forward", action: "next" }],
            activate: () => s.playerAction(player, "play"), adjust: d => s.playerAction(player, d < 0 ? "previous" : "next"),
            button: action => s.playerAction(player, action)
        }] })
        var prs = gh.myPullRequests.length + gh.reviewRequests.length, notifications = gh.notifications.length
        blocks.push({ type: "stats", items: [usageStat("Claude"), usageStat("Codex"),
            { icon: "git-branch", label: "GitHub", value: String(prs + notifications), sub: prs + " PRs · " + notifications + " notifications" }] })
        return blocks
    }
}
