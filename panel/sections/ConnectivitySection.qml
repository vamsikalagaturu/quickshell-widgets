import QtQuick
import Quickshell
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
        passwordShown = false
        armed = ""
        mainTab = activeTab
        editUuid = uuid
        currentTab = ""
        editor.open(uuid)
        Conn.ConnectivityService.readPassword(uuid)
        reset()
        Qt.callLater(scrollToTop)
    }
    property string mainTab: ""
    function closeSettings() {
        editUuid = ""
        passwordShown = false
        Conn.ConnectivityService.passwords = ({})
        currentTab = mainTab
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
        if (btAddress) { closeDevice(); return true }
        return false
    }

    property string btAddress: ""
    function openDevice(address) {
        mainTab = activeTab
        btAddress = address
        currentTab = ""
        reset()
        Qt.callLater(scrollToTop)
    }
    function closeDevice() {
        btAddress = ""
        armed = ""
        currentTab = mainTab
        reset()
        Qt.callLater(scrollToTop)
    }

    property bool passwordShown: false
    property string armed: ""
    Timer { id: disarm; interval: 4000; onTriggered: root.armed = "" }
    function confirmRow(id, row, action) {
        var armedNow = armed === id
        return Object.assign(row, {
            id: id, title: armedNow ? row.title + "?" : row.title, sub: armedNow ? "Click again to confirm" : row.sub,
            trail: armedNow ? "chip" : "none", value: "Confirm", tone: "danger",
            activate: () => { if (root.armed !== id) { root.armed = id; disarm.restart() } else { root.armed = ""; action() } } })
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

    blocks: editUuid ? settingsBlocks() : btAddress ? deviceBlocks() : mainBlocks()

    function deviceBlocks() {
        var s = Conn.ConnectivityService
        var d = s.devices.find(x => x.address === btAddress)
        var back = () => root.closeDevice()
        if (!d) return [{ type: "hero", icon: "bluetooth", title: "Device gone", sub: btAddress, onBack: back }]
        var name = d.name || d.deviceName || d.address
        var chips = []
        if (d.batteryAvailable) chips.push({ label: "Battery " + Math.round(d.battery * 100) + "%", tone: d.battery < 0.2 ? "warn" : "ok" })
        return [
            { type: "hero", icon: String(d.icon).indexOf("headphone") >= 0 || String(d.icon).indexOf("headset") >= 0 ? "headphones" : "bluetooth",
              title: name, sub: d.address + " · " + (d.connected ? "Connected" : d.paired || d.bonded ? "Paired" : "Not paired"),
              chips: chips, onBack: back },
            { type: "group", title: "Device", rows: [
                { id: "bt-connect", icon: "bluetooth", title: d.connected ? "Disconnect" : "Connect", trail: "none",
                  activate: () => s.activateBluetooth(d) },
                { id: "bt-trust", icon: "shield-check", title: "Trusted", sub: "Reconnects without asking", trail: "toggle",
                  on: d.trusted, toggle: () => d.trusted = !d.trusted },
                confirmRow("bt-forget", { icon: "trash-2", title: "Forget device", sub: "Unpair; it has to pair again to connect" },
                           () => { d.forget(); root.closeDevice() })
            ] }
        ]
    }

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
        var mainNets = topList(s.networks, n => n.connected || n === pskNetwork || !!wifiUuid(n))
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

        var mainDevs = topList(s.devices, d => d.connected || d.paired || d.bonded)
        var otherDevs = s.devices.length - mainDevs.length
        var btRows = (!!query.trim() || btShowAll ? s.devices : mainDevs).map(d => {
            var known = d.paired || d.bonded
            return { id: "bt-" + d.address, icon: "bluetooth", title: d.name || d.deviceName || d.address,
                sub: (d.connected ? "Connected" : d.pairing ? "Pairing…" : known ? "Paired" : "Available")
                     + (d.batteryAvailable ? " · battery " + Math.round(d.battery * 100) + "%" : ""),
                active: d.connected, trail: d.connected || d.pairing ? "chip" : "value", tone: d.pairing ? "warn" : "ok",
                value: d.connected ? "Disconnect" : d.pairing ? "Cancel" : known ? "Connect" : "Pair",
                activate: () => s.activateBluetooth(d),
                details: known ? () => root.openDevice(d.address) : undefined }
        })
        if (otherDevs > 0 && !query.trim())
            btRows.push(moreRow("bt-more", btShowAll, otherDevs === 1 ? "1 more device" : otherDevs + " more devices",
                                () => root.btShowAll = !root.btShowAll))
        if (!btRows.length) btRows.push({ title: s.adapter ? "No devices found" : "No Bluetooth adapter", trail: "none" })

        var wiredRows = [{ id: "wired", icon: "ethernet-port", title: wired ? wired.name : "No wired device",
            sub: wired && wired.connected ? "Connected" : "No link",
            trail: "chip", value: wired && wired.connected ? "Connected" : "No link", tone: wired && wired.connected ? "ok" : "warn",
            details: s.ethConn ? () => root.openSettings(s.ethConn.uuid) : undefined }]
        if (wired) wiredRows.push({ icon: "refresh-cw", title: "Autoconnect", trail: "toggle", on: wired.autoconnect, toggle: () => s.toggleAutoconnect() })

        var vpnRows = s.vpns.map(v => ({ id: "vpn-" + v.uuid, icon: v.active ? "shield-check" : "shield", title: v.name,
            sub: (v.type === "wireguard" ? "WireGuard" : "VPN") + (s.vpnBusy === v.uuid ? " · working…" : v.active ? " · Connected" : ""),
            active: v.active, trail: v.active ? "chip" : "value", value: v.active ? "Disconnect" : "Connect", tone: "ok",
            activate: () => { if (!s.vpnBusy) s.toggleVpn(v) } }))
        if (s.vpnError) vpnRows.push({ title: "VPN failed", sub: s.vpnError, subTone: "danger", trail: "none" })

        var cur = currentUuid()
        var tabs = [
            { id: "wifi", label: "Wi-Fi", icon: "wifi" },
            { id: "bluetooth", label: "Bluetooth", icon: "bluetooth" },
            { id: "wired", label: "Wired", icon: "ethernet-port" }
        ]
        if (s.vpns.length) tabs.push({ id: "vpn", label: "VPN", icon: "shield" })
        tabs.push({ id: "speed", label: "Speed test", icon: "gauge" })
        return [
            { type: "hero", icon: net ? "wifi" : "ethernet-port",
              title: net ? "Connected to " + net.name : wired && wired.connected ? "Connected to " + wired.name : "Not connected",
              sub: details.join(" · "), chips: [{ label: status, tone: online ? "ok" : "warn" }],
              facts: connectionFacts(), expanded: root.heroExpanded,
              onToggle: () => root.heroExpanded = !root.heroExpanded,
              onDetails: cur ? () => root.openSettings(cur) : undefined },
            { type: "group", rows: [{ id: "airplane", icon: "plane", title: "Airplane mode",
                sub: s.airplane ? "Wi-Fi and Bluetooth are off" : "Turns Wi-Fi and Bluetooth off", trail: "toggle",
                on: s.airplane, toggle: () => s.setAirplane(!s.airplane) }] },
            { type: "tabs", items: tabs },
            { type: "group", tab: "wifi", title: "Wi-Fi", toggle: s.wifiEnabled, onToggled: () => s.toggleWifi(), rows: wifiRows,
              action: s.wifiEnabled ? (s.wifiRescanning ? "Scanning…" : "Rescan") : "", actionBusy: s.wifiRescanning,
              onAction: () => { if (!s.wifiRescanning) s.rescanWifi() } },
            { type: "group", tab: "wifi", title: "Hotspot", rows: hotspotRows() },
            { type: "group", tab: "bluetooth", title: "Bluetooth", toggle: !!(s.adapter && s.adapter.enabled), onToggled: () => s.toggleBluetooth(), rows: btRows,
              action: s.adapter && s.adapter.enabled ? (s.adapter.discovering ? "Stop scan" : "Scan") : "",
              busy: !!(s.adapter && s.adapter.discovering),
              onAction: () => s.toggleBluetoothScan() },
            { type: "group", tab: "wired", title: "Wired", rows: wiredRows },
            { type: "group", tab: "vpn", title: "VPN", rows: vpnRows }
        ].concat(speedBlocks().map(b => Object.assign(b, { tab: "speed" })))
    }

    property bool heroExpanded: false

    function secretRow(id, title, secret) {
        return { id: id, icon: "lock", title: title,
                 sub: !secret ? "Not available" : passwordShown ? secret : "•".repeat(Math.min(secret.length, 16)),
                 trail: "buttons", buttons: [{ icon: passwordShown ? "eye-off" : "eye", action: "reveal" }, { icon: "copy", action: "copy" }],
                 button: action => {
                     if (action === "reveal") root.passwordShown = !root.passwordShown
                     else if (secret) Quickshell.clipboardText = secret
                 } }
    }
    function hotspotRows() {
        var s = Conn.ConnectivityService
        var rows = [{ id: "hotspot", icon: "radio-tower", title: "Hotspot",
            sub: s.hotspotBusy ? "Working…" : s.hotspotError ? s.hotspotError : s.hotspotActive ? "Sharing this computer's connection"
                 : "Share the connection; Wi-Fi disconnects while it runs",
            subTone: s.hotspotError ? "danger" : "", trail: "toggle", on: s.hotspotActive,
            toggle: () => { if (!s.hotspotBusy) s.setHotspot(!s.hotspotActive) } }]
        if (s.hotspotActive) {
            rows.push({ id: "hotspot-ssid", icon: "wifi", title: "Network name", trail: "value", value: s.hotspotInfo.ssid || "…" })
            rows.push(secretRow("hotspot-password", "Password", s.hotspotInfo.password || ""))
        }
        return rows
    }

    function signalIcon(percent) {
        return percent < 0 ? "wifi" : percent >= 67 ? "wifi" : percent >= 34 ? "wifi-high" : "wifi-low"
    }
    property bool wifiShowAll: false
    property bool btShowAll: false

    // Pinned items first, then the list's own order (strongest signal first) up to five.
    function topList(list, pinned) {
        var top = list.filter(pinned)
        for (var item of list) {
            if (top.length >= 5) break
            if (top.indexOf(item) < 0) top.push(item)
        }
        return list.filter(item => top.indexOf(item) >= 0)
    }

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
        if (e.applyError) chips.push({ label: "Apply failed", tone: "danger" })
        else if (e.applyOk) chips.push({ label: "Applied", tone: "ok" })
        var out = [{ type: "hero", icon: c.type === "wifi" ? "wifi" : "ethernet-port", title: c.name || "Connection",
                     sub: e.applyError || [c.type === "wifi" ? "Wi-Fi" : "Ethernet", c.device].filter(x => !!x).join(" · "),
                     chips: chips, onBack: back,
                     button: { label: e.applying ? "Applying…" : "Apply", busy: e.applying, onClick: () => e.doApply() } }]
        var groups = {}, order = []
        for (var item of e.editItems) {
            if (item.group === "action") continue
            var g = item.group === "reactivate" ? "conn" : item.group
            if (!groups[g]) { groups[g] = []; order.push(g) }
            groups[g].push(settingRow(item))
        }
        var labels = { conn: "Connection", ipv4: "IPv4", ipv6: "IPv6", link: "Link", wifi: "Wi-Fi" }
        out.push({ type: "tabs", items: order.map(g => ({ id: "set-" + g, label: labels[g] || g })) })
        order.forEach(g => out.push({ type: "group", tab: "set-" + g, title: e.groupLabel(g), rows: groups[g] }))
        var s = Conn.ConnectivityService
        var manage = []
        if (c.type === "wifi" && !c.eap) manage.push(secretRow("wifi-password", "Password", s.passwords[c.uuid] || ""))
        manage.push(confirmRow("forget", { icon: "trash-2", title: "Forget network", sub: "Deletes the saved connection and its password" },
                               () => { s.forgetConnection(c.uuid); root.closeSettings() }))
        out.push({ type: "group", tab: "set-conn", title: "Saved network", rows: manage })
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
