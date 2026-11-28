import QtQuick
import "../ui" as UI
import "../services/volume" as Volume

UI.SectionPage {
    id: root
    sectionName: "Volume"

    function audioRows(nodes, kind) {
        var rows = []
        for (let node of nodes) {
            if (!node || !node.audio) continue
            let record = { kind: kind, node: node }
            let active = Volume.VolumeService.isDefault(record)
            let muted = node.audio.muted
            rows.push({
                id: kind + node.id, icon: kind === "source" || kind === "recstream" ? (muted ? "mic-off" : "mic") : (muted ? "volume-x" : "volume-2"),
                title: Volume.VolumeService.label(node), sub: (active ? "Default · " : "") + (muted ? "Muted" : (kind === "stream" ? "Playback" : kind === "recstream" ? "Recording" : "Audio device")),
                active: active, trail: "slider", level: node.audio.volume,
                activate: () => Volume.VolumeService.makeDefault(record),
                setLevel: v => Volume.VolumeService.setVolume(record, v),
                adjust: d => Volume.VolumeService.adjustNode(node, d * 0.05)
            })
            rows.push({ id: kind + node.id + "mute", icon: muted ? "volume-x" : "volume-2", title: (muted ? "Unmute " : "Mute ") + Volume.VolumeService.label(node),
                trail: "buttons", buttons: [{ icon: muted ? "volume-x" : "volume-2", action: "mute" }],
                activate: () => Volume.VolumeService.toggleNode(node), button: () => Volume.VolumeService.toggleNode(node) })
        }
        return rows
    }
    blocks: {
        var s = Volume.VolumeService
        var output = audioRows(s.sinks, "sink")
        var input = audioRows(s.sources, "source")
        var apps = audioRows(s.playbackStreams, "stream").concat(audioRows(s.recordStreams, "recstream"))
        var players = s.players.map(p => ({
            id: p.dbusName, icon: "music", title: s.playerLabel(p), sub: p.identity,
            active: p.isPlaying, trail: "buttons", buttons: [
                { icon: "skip-back", action: "previous" },
                { icon: p.isPlaying ? "pause" : "play", action: "play" },
                { icon: "skip-forward", action: "next" } ],
            activate: () => s.playerAction(p, "play"),
            adjust: d => s.playerAction(p, d < 0 ? "previous" : "next"),
            button: action => s.playerAction(p, action)
        }))
        var pending = s.pendingProfile
        var profiles = s.cards.map(c => ({
            id: c.name, icon: c.bluetooth ? "bluetooth" : "speaker", title: c.label,
            sub: s.profileLabel(c) + (pending[c.name] ? " · Press Enter to apply" : ""), trail: "value", value: "Change",
            adjust: d => s.cycleProfile(c, d), activate: () => s.applyProfile(c)
        }))
        return [ { type: "group", title: "Output", rows: output },
                 { type: "group", title: "Input", rows: input },
                 { type: "group", title: "Apps", rows: apps },
                 { type: "group", title: "Now playing", rows: players },
                 { type: "group", title: "Profiles", rows: profiles } ]
    }
}
