import QtQuick
import Quickshell.Networking
import "../../common"
import "../services/connectivity" as Conn
import "../ui" as UI

UI.SectionPage {
    id: root
    sectionName: "Connectivity"
    property bool serviceActive: false
    function syncService() {
        if (visible && !serviceActive) { Conn.ConnectivityService.acquire(); serviceActive = true }
        else if (!visible && serviceActive) { Conn.ConnectivityService.release(); serviceActive = false }
    }
    onVisibleChanged: syncService()
    Component.onCompleted: syncService()
    Component.onDestruction: if (serviceActive) Conn.ConnectivityService.release()

    property string editUuid: ""
    property var pskNetwork: null
    property Conn.ConnEditor editor: Conn.ConnEditor {
        onApplyOkChanged: if (applyOk) Conn.ConnectivityService.refreshConns()
    }

    function openSettings(uuid) {
        if (!uuid) return
        pskNetwork = null
        editUuid = uuid
        editor.open(uuid)
        reset()
        Qt.callLater(scrollToTop)
    }
    function closeSettings() {
        editUuid = ""
        reset()
        Qt.callLater(scrollToTop)
    }
    function promptPsk(n) {
        pskNetwork = n
        Qt.callLater(() => {
            selectedIndex = entries.findIndex(e => e.item.id === "psk")
            var row = selectedTarget()
            if (row) row.beginEdit()
        })
    }
    escapeHandler: () => {
        if (pskNetwork) { pskNetwork = null; return true }
        if (editUuid) { closeSettings(); return true }
        return false
    }
    function wifiUuid(n) {
        var s = Conn.ConnectivityService
        var scan = s.scanBySsid[n.name]
        if (scan && scan.uuid) return scan.uuid
        var c = s.connList.find(c => c.type === "wifi" && c.name === n.name)
        return c ? c.uuid : ""
    }
    function currentUuid() {
        var s = Conn.ConnectivityService
        if (s.connectedNet) return wifiUuid(s.connectedNet)
        return s.wiredDevice && s.wiredDevice.connected && s.ethConn ? s.ethConn.uuid : ""
    }

    blocks: editUuid ? settingsBlocks() : mainBlocks()

    function mainBlocks() {
        var s = Conn.ConnectivityService
        var wifi = s.wifiDevice, wired = s.wiredDevice, net = s.connectedNet
        var info = wifi ? s.activeInfo[wifi.name] : null
        var scan = s.connectedScan
        var online = s.connectivity === NetworkConnectivity.Full
        var status = online ? "Internet online" : s.connectivity === NetworkConnectivity.Portal ? "Captive portal" : s.connectivity === NetworkConnectivity.Limited ? "Internet limited" : "Internet offline"
        var details = []
        if (wifi) details.push(wifi.name)
        if (info && info.ip4 && info.ip4.length) details.push(info.ip4[0])
        if (scan && scan.band) details.push(scan.band)
        if (scan && scan.rate) details.push(scan.rate)

        var wifiRows = []
        var allNets = !!query.trim() || wifiShowAll
        var mainNets = s.networks.filter(n => n.connected || n === pskNetwork || !!wifiUuid(n))
        var otherNets = s.networks.length - mainNets.length
        for (var n of allNets ? s.networks : mainNets) {
            var detail = s.scanBySsid[n.name]
            var uuid = wifiUuid(n)
            var sub = [n.connected ? "Connected" : uuid ? "Saved" : "Available"]
            if (detail && detail.security) sub.push(detail.security)
            var net_ = n
            wifiRows.push({ id: "wifi-" + n.name,
                icon: signalIcon(detail ? detail.signal : -1),
                title: n.name || "Hidden network", sub: sub.join(" · "), active: n.connected,
                trail: n.connected ? "chip" : "value", tone: "ok",
                value: n.connected ? "Disconnect" : "Connect",
                activate: (nn => () => { if (s.needsPsk(nn)) root.promptPsk(nn); else s.activateNetwork(nn) })(net_),
                details: uuid ? (u => () => root.openSettings(u))(uuid) : undefined })
            if (pskNetwork === n)
                wifiRows.push({ id: "psk", icon: "lock", title: "Password", sub: "Enter to join " + n.name + " · Esc to cancel",
                    trail: "field", secret: true, placeholder: "Wi-Fi password",
                    commit: (nn => text => { if (text) nn.connectWithPsk(text); root.pskNetwork = null })(net_) })
        }
        if (otherNets > 0 && !query.trim())
            wifiRows.push(moreRow("wifi-more", wifiShowAll, otherNets === 1 ? "1 other network" : otherNets + " other networks",
                                  () => root.wifiShowAll = !root.wifiShowAll))
        if (!wifiRows.length) wifiRows.push({ title: wifi ? (s.wifiEnabled ? "No networks found" : "Wi-Fi is off") : "No Wi-Fi device", trail: "none" })

        var mainDevs = s.devices.filter(d => d.connected || d.paired || d.bonded)
        var otherDevs = s.devices.length - mainDevs.length
        var btRows = (!!query.trim() || btShowAll ? s.devices : mainDevs).map(d => ({ id: "bt-" + d.address, icon: "bluetooth", title: d.name || d.deviceName || d.address,
            sub: (d.connected ? "Connected" : d.paired || d.bonded ? "Paired" : "Available") + (d.batteryAvailable ? " · battery " + Math.round(d.battery * 100) + "%" : ""),
            active: d.connected, trail: d.connected ? "chip" : "value", value: d.connected ? "Connected" : "Connect", tone: "ok", activate: () => s.activateBluetooth(d) }))
        if (otherDevs > 0 && !query.trim())
            btRows.push(moreRow("bt-more", btShowAll, otherDevs === 1 ? "1 more device" : otherDevs + " more devices",
                                () => root.btShowAll = !root.btShowAll))
        if (!btRows.length) btRows.push({ title: s.adapter ? "No devices found" : "No Bluetooth adapter", trail: "none" })

        var wiredRows = [{ id: "wired", icon: "ethernet-port", title: wired ? wired.name : "No wired device",
            sub: wired && wired.connected ? "Connected" : "No link",
            trail: "chip", value: wired && wired.connected ? "Connected" : "No link", tone: wired && wired.connected ? "ok" : "warn",
            details: s.ethConn ? () => root.openSettings(s.ethConn.uuid) : undefined }]
        if (wired) wiredRows.push({ icon: "refresh-cw", title: "Autoconnect", trail: "toggle", on: wired.autoconnect, toggle: () => s.toggleAutoconnect() })

        var cur = currentUuid()
        return [
            { type: "hero", icon: net ? "wifi" : "ethernet-port",
              title: net ? "Connected to " + net.name : wired && wired.connected ? "Connected to " + wired.name : "Not connected",
              sub: details.join(" · "), chips: [{ label: status, tone: online ? "ok" : "warn" }],
              facts: connectionFacts(), expanded: root.heroExpanded,
              onToggle: () => root.heroExpanded = !root.heroExpanded,
              onDetails: cur ? () => root.openSettings(cur) : undefined },
            { type: "group", title: "Wi-Fi", toggle: s.wifiEnabled, onToggled: () => s.toggleWifi(), rows: wifiRows,
              action: s.wifiEnabled ? (s.wifiRescanning ? "Scanning…" : "Rescan") : "", actionBusy: s.wifiRescanning,
              onAction: () => { if (!s.wifiRescanning) s.rescanWifi() } },
            { type: "group", title: "Bluetooth", toggle: !!(s.adapter && s.adapter.enabled), onToggled: () => s.toggleBluetooth(), rows: btRows,
              action: s.adapter && s.adapter.enabled ? (s.adapter.discovering ? "Stop scan" : "Scan") : "",
              busy: !!(s.adapter && s.adapter.discovering),
              onAction: () => s.toggleBluetoothScan() },
            { type: "group", title: "Wired", rows: wiredRows }
        ].concat(speedBlocks())
    }

    property bool heroExpanded: false

    function signalIcon(percent) {
        return percent < 0 ? "wifi" : percent >= 67 ? "wifi" : percent >= 34 ? "wifi-high" : "wifi-low"
    }
    property bool wifiShowAll: false
    property bool btShowAll: false

    function moreRow(id, open, label, toggle) {
        return { id: id, icon: open ? "chevron-up" : "chevron-down", title: open ? "Show fewer" : label,
                 trail: "none", activate: toggle }
    }

    function connectionFacts() {
        var s = Conn.ConnectivityService
        var dev = s.connectedNet ? s.wifiDevice : s.wiredDevice && s.wiredDevice.connected ? s.wiredDevice : null
        if (!dev) return []
        var info = s.activeInfo[dev.name] || {}
        var out = []
        function add(label, value) { if (value !== undefined && value !== null && String(value) !== "") out.push(label, String(value)) }
        add("Interface", dev.name)
        add("MAC", info.mac)
        add("IPv4", (info.ip4 || []).join("\n"))
        add("Gateway", info.gw4)
        add("DNS", (info.dns || []).join("\n"))
        add("IPv6", (info.ip6 || []).join("\n"))
        var scan = s.connectedScan
        if (s.connectedNet && scan) {
            add("BSSID", scan.bssid)
            add("Security", scan.security)
            add("Signal", scan.signal + "%")
            add("Channel", scan.chan + (scan.freq ? " · " + scan.freq : ""))
            add("Band", scan.band)
            add("Rate", scan.rate)
        }
        return out
    }

    function speedBlocks() {
        var t = Conn.SpeedTest
        var mbps = v => v > 0 ? v.toFixed(v >= 100 ? 0 : 1) : "—"
        var durations = [5, 10, 20, 30]
        var note = t.running ? (t.phase === "down" ? "Testing download…" : t.phase === "up" ? "Testing upload…" : "Measuring latency…")
                 : t.errorMsg ? t.errorMsg : t.colo ? "Cloudflare · " + t.colo : "Cloudflare"
        var during = phase => t.running && t.phase === phase ? t.pct : undefined
        return [
            { type: "stats", title: "Speed test", note: note, noteTone: t.errorMsg && !t.running ? "danger" : "",
              action: t.running ? "Stop" : "Run test", onAction: () => t.running ? t.abort() : t.start(),
              items: [
                { icon: "arrow-down", label: "Download", value: mbps(t.down), unit: "Mbit/s", active: t.running && t.phase === "down",
                  level: during("down"), sub: t.running && t.phase === "down" ? Math.round(t.pct * 100) + "%" : "" },
                { icon: "arrow-up", label: "Upload", value: t.uploadEnabled ? mbps(t.up) : "off", unit: t.uploadEnabled ? "Mbit/s" : "", active: t.running && t.phase === "up",
                  level: during("up"), sub: t.running && t.phase === "up" ? Math.round(t.pct * 100) + "%" : "" },
                { icon: "activity", label: "Latency", value: t.ping > 0 ? t.ping.toFixed(0) : "—", unit: "ms", active: t.running && t.phase === "latency",
                  level: during("latency"), sub: t.jitter > 0 ? "jitter " + t.jitter.toFixed(1) + " ms" : "" }
              ] },
            { type: "group", rows: [
                { icon: "arrow-up", title: "Test upload", trail: "toggle", on: t.uploadEnabled, toggle: () => t.uploadEnabled = !t.uploadEnabled },
                { icon: "timer", title: "Duration per direction", trail: "choice", value: t.duration + " s",
                  adjust: d => { var i = durations.indexOf(t.duration); t.duration = durations[Math.max(0, Math.min(durations.length - 1, (i < 0 ? 1 : i) + d))] } }
            ] }
        ]
    }

    function settingsBlocks() {
        var e = editor, c = e.loaded
        var back = () => root.closeSettings()
        if (!e.ready)
            return [{ type: "hero", icon: "refresh-cw", title: "Loading connection…", sub: "", onBack: back }]
        var chips = []
        if (c.eap) chips.push({ label: "EAP read-only", tone: "warn" })
        var out = [{ type: "hero", icon: c.type === "wifi" ? "wifi" : "ethernet-port", title: c.name || "Connection",
                     sub: [c.type === "wifi" ? "Wi-Fi" : "Ethernet", c.device, c.uuid].filter(x => !!x).join(" · "), chips: chips,
                     onBack: back }]
        var groups = {}, order = []
        for (var item of e.editItems) {
            if (item.group === "reactivate" || item.group === "action") continue
            if (!groups[item.group]) { groups[item.group] = []; order.push(item.group) }
            groups[item.group].push(settingRow(item))
        }
        order.forEach(g => out.push({ type: "group", title: e.groupLabel(g), rows: groups[g] }))
        var reactivate = e.editItems.find(i => i.group === "reactivate")
        out.push({ type: "group", title: "Apply", rows: [
            settingRow(reactivate),
            { id: "apply", icon: "check", title: e.applying ? "Applying…" : e.applyError ? "Apply failed" : e.applyOk ? "Applied" : "Apply changes",
              sub: e.applyError || "Writes the settings to NetworkManager", subTone: e.applyError ? "danger" : "",
              trail: "button", value: "Apply", busy: e.applying, activate: () => e.doApply() }
        ] })
        return out
    }

    function settingRow(item) {
        var e = editor
        var row = { id: "set-" + item.group + "-" + item.key, title: item.label }
        if (item.kind === "toggle")
            return Object.assign(row, { trail: "toggle", on: !!e.getDraft(item), toggle: () => e.setDraft(item, !e.getDraft(item)) })
        if (item.kind === "seg")
            return Object.assign(row, { trail: "choice", value: e.optionLabel(item), adjust: d => e.cycle(item, d) })
        return Object.assign(row, { trail: "field", value: String(e.getDraft(item)), numeric: !!item.numeric,
                                    placeholder: "not set", commit: text => e.setDraft(item, text) })
    }
}
