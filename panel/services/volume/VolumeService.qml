pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire

Singleton {
    id: win
    // Nodes publish volume/mute only while they are bound. Track every audio
    // node we might draw, not just the default ones.
    readonly property var audioNodes: Pipewire.nodes.values.filter(n => n.audio)
    PwObjectTracker { objects: win.audioNodes }

    readonly property var sinks: audioNodes.filter(n => n.isSink && !n.isStream)
    readonly property var sources: audioNodes.filter(n => !n.isSink && !n.isStream)
    // A mic capture is a stream too -- filing it under "playing" is how a
    // Zoom call ends up looking like music.
    readonly property var playbackStreams: audioNodes.filter(n => n.isStream && n.isSink)
    readonly property var recordStreams: audioNodes.filter(n => n.isStream && !n.isSink)

    // Transport for whatever is actually playing. The per-app stream rows above
    // already carry app volume, so these rows carry title/artist instead.
    readonly property var players: {
        // playerctld proxies the most recently active player: a mirror, not a player.
        var all = Mpris.players.values.filter(p => p.canControl && p.dbusName !== "org.mpris.MediaPlayer2.playerctld")
        // VLC registers both `…MediaPlayer2.vlc` and `….vlc.instance987498`:
        // the same player twice. Drop any name that is a prefix of another.
        // Two Firefox tabs still get a row each -- neither of their instance
        // names is a prefix of the other.
        return all.filter(p => !all.some(o => o !== p
            && o.dbusName.indexOf(p.dbusName + ".") === 0))
    }

    // ---- card profiles ----
    property var cards: []
    // card name -> profile picked with h/l but not yet applied with Enter
    property var pendingProfile: ({})

    function parseCards(text) {
        var list
        try { list = JSON.parse(text) } catch (e) { return win.cards }
        return list.map(c => ({
            name: c.name,
            label: c.properties["device.description"] || c.name,
            bluetooth: c.name.indexOf("bluez_card.") === 0,
            active: c.active_profile,
            profiles: Object.keys(c.profiles)
                .filter(p => c.profiles[p].available)
                .map(p => ({ name: p, label: c.profiles[p].description }))
        }))
    }

    function refreshCards() {
        cardsProc.running = false
        cardsProc.running = true
    }

    function shownProfile(card) {
        return win.pendingProfile[card.name] || card.active
    }

    function profileLabel(card) {
        var name = shownProfile(card)
        var p = card.profiles.find(x => x.name === name)
        return p ? p.label : name
    }

    function setPending(card, name) {
        var next = Object.assign({}, win.pendingProfile)
        if (name === card.active) delete next[card.name]
        else next[card.name] = name
        win.pendingProfile = next
    }

    function cycleProfile(card, delta) {
        if (card.profiles.length === 0) return
        var i = card.profiles.findIndex(x => x.name === shownProfile(card))
        var n = card.profiles.length
        setPending(card, card.profiles[(i + delta + n) % n].name)
    }

    function applyProfile(card) {
        var name = win.pendingProfile[card.name]
        if (!name) return
        Quickshell.execDetached(["pactl", "set-card-profile", card.name, name])
        setPending(card, card.active)
    }

    Process {
        id: cardsProc
        command: ["pactl", "-f", "json", "list", "cards"]
        stdout: StdioCollector {
            onStreamFinished: win.cards = win.parseCards(text)
        }
    }

    // One profile switch fires a burst of card events; read once per burst.
    Timer {
        id: cardsDebounce
        interval: 150
        onTriggered: win.refreshCards()
    }

    Process {
        id: cardWatch
        running: true
        command: ["pactl", "subscribe"]
        stdout: SplitParser {
            onRead: line => { if (line.indexOf(" on card ") !== -1) cardsDebounce.restart() }
        }
        // dies with pipewire-pulse; come back once it has restarted
        onExited: watchRestart.start()
    }

    Timer {
        id: watchRestart
        interval: 2000
        onTriggered: { cardWatch.running = true; win.refreshCards() }
    }

    Component.onCompleted: refreshCards()

    function playerLabel(p) {
        var t = p.trackTitle || p.identity || "unknown"
        return p.trackArtist ? t + "  —  " + p.trackArtist : t
    }

    // A row can briefly outlive its node: Pipewire nulls a removed device
    // before the model above rebuilds without it.
    function label(n) {
        if (!n) return ""
        if (n.isStream)
            return n.properties["application.name"] || n.description || n.name
        return n.description || n.nickname || n.name
    }

    readonly property bool ready: Pipewire.ready
    function isDefault(r) {
        if (r.kind === "player") return r.player.isPlaying
        if (r.kind === "sink") return Pipewire.defaultAudioSink === r.node
        if (r.kind === "source") return Pipewire.defaultAudioSource === r.node
        return false
    }
    function setVolume(r, v) {
        if (r && r.node && r.node.audio) r.node.audio.volume = Math.max(0, Math.min(1, v))
    }
    function toggleNode(n) { if (n && n.audio) n.audio.muted = !n.audio.muted }
    function adjustNode(n, delta) {
        if (!n || !n.audio) return
        setVolume({ node: n }, n.audio.volume + delta)
        if (delta > 0 && n.audio.muted) toggleNode(n)
    }
    function playerAction(p, action) {
        if (!p) return
        if (action === "previous" && p.canGoPrevious) p.previous()
        else if (action === "next" && p.canGoNext) p.next()
        else if (action === "play") p.togglePlaying()
    }
    function makeDefault(r) {
        if (r.kind === "sink") Pipewire.preferredDefaultAudioSink = r.node
        else if (r.kind === "source") Pipewire.preferredDefaultAudioSource = r.node
    }

    // ---- stream routing ----
    // Moving a stream goes through pactl: Pipewire's node id is the stream's
    // "object.id" property there, and the move takes pactl's own index.
    property var streamRoutes: ({})   // pipewire node id -> { index, device: device name }
    function refreshRoutes() { if (!routesProc.running) routesProc.running = true }
    function routeOf(stream) { return stream ? streamRoutes[stream.id] || null : null }
    function moveStream(stream, device) {
        var route = routeOf(stream)
        if (!route || !device) return
        var cmd = stream.isSink ? "move-sink-input" : "move-source-output"
        moveProc.exec(["pactl", cmd, String(route.index), device.name])
    }
    Process {
        id: routesProc
        command: ["sh", "-c", "pactl -f json list sink-inputs; echo; pactl -f json list source-outputs; echo; pactl -f json list sinks; echo; pactl -f json list sources"]
        stdout: StdioCollector {
            onStreamFinished: {
                var parts = text.trim().split("\n").filter(l => l.trim().length)
                if (parts.length < 4) return
                try {
                    var inputs = JSON.parse(parts[0]), outputs = JSON.parse(parts[1])
                    var sinkNames = {}, sourceNames = {}
                    for (var s of JSON.parse(parts[2])) sinkNames[s.index] = s.name
                    for (var t of JSON.parse(parts[3])) sourceNames[t.index] = t.name
                    var routes = {}
                    for (var i of inputs) routes[i.properties["object.id"]] = { index: i.index, device: sinkNames[i.sink] }
                    for (var o of outputs) routes[o.properties["object.id"]] = { index: o.index, device: sourceNames[o.source] }
                    win.streamRoutes = routes
                } catch (e) {}
            }
        }
    }
    Process { id: moveProc; onExited: win.refreshRoutes() }
}
