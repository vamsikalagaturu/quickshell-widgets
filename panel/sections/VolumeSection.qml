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
            let input = kind === "source" || kind === "recstream"
            rows.push({
                id: kind + node.id, icon: input ? (muted ? "mic-off" : "mic") : (muted ? "volume-x" : "volume-2"),
                title: Volume.VolumeService.label(node),
                sub: (active ? "Default · " : "") + (muted ? "Muted" : (kind === "stream" ? "Playback" : kind === "recstream" ? "Recording" : "Audio device")),
                active: active, trail: "slider", level: node.audio.volume,
                muted: muted, muteIcon: input ? (muted ? "mic-off" : "mic") : (muted ? "volume-x" : "volume-2"),
                toggleMute: () => Volume.VolumeService.toggleNode(node),
                activate: () => Volume.VolumeService.makeDefault(record),
                setLevel: v => Volume.VolumeService.setVolume(record, v),
                adjust: d => Volume.VolumeService.adjustNode(node, d * 0.05)
            })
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
        var profiles = s.cards.map(c => ({
            id: c.name, icon: c.bluetooth ? "bluetooth" : "speaker", title: c.label,
            sub: "Profile", trail: "choice", value: s.profileLabel(c),
            adjust: d => { s.cycleProfile(c, d); s.applyProfile(c) }
        }))
        var none = text => [{ title: text, trail: "none" }]
        return [
            { type: "tabs", items: [
                { id: "devices", label: "Devices", icon: "speaker" },
                { id: "apps", label: "Apps", icon: "layers", count: apps.length },
                { id: "playing", label: "Playing", icon: "music", count: players.length },
                { id: "profiles", label: "Profiles", icon: "settings" } ] },
            { type: "group", tab: "devices", title: "Output", rows: output.length ? output : none("No output devices") },
            { type: "group", tab: "devices", title: "Input", rows: input.length ? input : none("No input devices") },
            { type: "group", tab: "apps", title: "Apps", rows: apps.length ? apps : none("Nothing is playing or recording") },
            { type: "group", tab: "playing", title: "Now playing", rows: players.length ? players : none("No media players") },
            { type: "group", tab: "profiles", title: "Card profiles", rows: profiles.length ? profiles : none("No sound cards") }
        ]
    }
}
