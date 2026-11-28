pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Bluetooth
import "../../../common"

Singleton {
    id: service
    property int users: 0
    readonly property bool active: users > 0
    function acquire() { users++ }
    function release() { users = Math.max(0, users - 1) }
    readonly property var wifiDevice: findDevice(DeviceType.Wifi)
    readonly property var wiredDevice: findDevice(DeviceType.Wired)
    function findDevice(type) {
        var devices = Networking.devices.values
        for (var i = 0; i < devices.length; i++) if (devices[i].type === type) return devices[i]
        return null
    }
    readonly property bool wifiEnabled: Networking.wifiEnabled
    readonly property bool wifiHardwareEnabled: Networking.wifiHardwareEnabled
    readonly property var networks: wifiDevice ? wifiDevice.networks.values.slice().sort((a, b) => (b.connected - a.connected) || (b.signalStrength - a.signalStrength)) : []
    readonly property var connectedNet: networks.find(n => n.connected) || null
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var devices: adapter ? adapter.devices.values : []
    readonly property int connectivity: Networking.connectivity
    property var scanBySsid: ({})
    property var activeInfo: ({})
    property var connList: []
    readonly property var connectedScan: connectedNet ? (scanBySsid[connectedNet.name] || null) : null
    readonly property var ethConn: {
        var list = connList.filter(c => c.type === "ethernet")
        if (wiredDevice) for (var c of list) if (c.device === wiredDevice.name) return c
        return list.find(c => c.active) || list[0] || null
    }
    function toggleWifi() { Networking.wifiEnabled = !Networking.wifiEnabled }
    function toggleBluetooth() { if (adapter) adapter.enabled = !adapter.enabled }
    function activateBluetooth(d) {
        if (d.connected) d.disconnect()
        else if (d.paired || d.bonded) d.connect()
        else if (d.pairing) d.cancelPair()
        else { d.trusted = true; d.pair() }
    }
    // A device that finishes pairing from the panel connects straight away.
    Instantiator {
        model: service.devices
        delegate: Connections {
            required property var modelData
            target: modelData
            function onPairedChanged() { if (modelData.paired && !modelData.connected) modelData.connect() }
        }
    }
    function activateNetwork(n) { if (n.connected) n.disconnect(); else n.connect() }
    function needsPsk(n) { return n.security !== WifiSecurityType.Open && !n.known }
    function toggleAutoconnect() { if (wiredDevice) wiredDevice.autoconnect = !wiredDevice.autoconnect }
    function refreshScan() { if (!scanProc.running) scanProc.running = true }
    property bool wifiRescanning: false
    function rescanWifi() {
        if (!wifiDevice) return
        wifiRescanning = true
        wifiDevice.scannerEnabled = false
        Qt.callLater(() => { if (service.wifiDevice) service.wifiDevice.scannerEnabled = service.active })
        refreshScan()
        refreshActive()
    }
    function toggleBluetoothScan() { if (adapter) adapter.discovering = !adapter.discovering }
    // Android documents a discovery inquiry as about 12 s (BluetoothAdapter.startDiscovery).
    Timer {
        running: !!(service.adapter && service.adapter.discovering)
        interval: 12000
        onTriggered: if (service.adapter) service.adapter.discovering = false
    }
    function refreshActive() { if (!activeProc.running) activeProc.running = true }
    function refreshConns() { if (!connsProc.running) connsProc.running = true }
    onActiveChanged: if (active) { refreshScan(); refreshActive(); refreshConns(); refreshVpns() }
    Component.onCompleted: { refreshScan(); refreshActive(); refreshConns(); refreshVpns() }

    readonly property bool airplane: !wifiEnabled && !(adapter && adapter.enabled)
    function setAirplane(on) {
        Networking.wifiEnabled = !on
        if (adapter) adapter.enabled = !on
    }

    function forgetConnection(uuid) { forgetProc.exec(["nmcli", "connection", "delete", "uuid", uuid]) }
    Process { id: forgetProc; onExited: { service.refreshConns(); service.refreshScan() } }

    property var passwords: ({})
    function readPassword(uuid) {
        passwordProc.uuid = uuid
        passwordProc.exec(["nmcli", "-s", "-g", "802-11-wireless-security.psk", "connection", "show", "uuid", uuid])
    }
    Process {
        id: passwordProc
        property string uuid: ""
        stdout: StdioCollector {
            onStreamFinished: {
                var next = Object.assign({}, service.passwords)
                next[passwordProc.uuid] = text.trim()
                service.passwords = next
            }
        }
    }

    readonly property bool hotspotActive: !!(wifiDevice && activeInfo[wifiDevice.name] && activeInfo[wifiDevice.name].conn === "Hotspot")
    property var hotspotInfo: ({})
    property bool hotspotBusy: false
    property string hotspotError: ""
    function setHotspot(on) {
        if (!wifiDevice) return
        hotspotBusy = true
        hotspotError = ""
        hotspotProc.exec(on ? ["nmcli", "device", "wifi", "hotspot", "ifname", wifiDevice.name]
                            : ["nmcli", "connection", "down", "Hotspot"])
    }
    function refreshHotspotInfo() {
        if (wifiDevice) hotspotInfoProc.exec(["nmcli", "device", "wifi", "show-password", "ifname", wifiDevice.name])
    }
    onHotspotActiveChanged: if (hotspotActive) refreshHotspotInfo(); else hotspotInfo = ({})
    Process {
        id: hotspotProc
        stderr: StdioCollector { id: hotspotErr }
        onExited: code => {
            service.hotspotBusy = false
            if (code) service.hotspotError = hotspotErr.text.trim()
            service.refreshActive()
        }
    }
    Process {
        id: hotspotInfoProc
        stdout: StdioCollector {
            onStreamFinished: {
                var info = {}
                for (var line of text.split("\n")) {
                    var m = line.match(/^(SSID|Security|Password):\s*(.*)$/)
                    if (m) info[m[1].toLowerCase()] = m[2].trim()
                }
                service.hotspotInfo = info
            }
        }
    }

    property var vpns: []
    property string vpnBusy: ""
    function refreshVpns() { if (!vpnProc.running) vpnProc.running = true }
    function toggleVpn(v) {
        vpnBusy = v.uuid
        vpnToggleProc.exec(["nmcli", "connection", v.active ? "down" : "up", "uuid", v.uuid])
    }
    Process {
        id: vpnProc
        command: ["nmcli", "-g", "NAME,UUID,TYPE,ACTIVE", "connection", "show"]
        stdout: StdioCollector {
            id: vpnOut
            // nmcli -g escapes ':' inside a field as '\:'.
            onStreamFinished: service.vpns = vpnOut.text.split("\n").map(line => line.split(/(?<!\\):/).map(f => f.replace(/\\:/g, ":")))
                .filter(f => f.length >= 4 && (f[2] === "vpn" || f[2] === "wireguard"))
                .map(f => ({ name: f[0], uuid: f[1], type: f[2], active: f[3] === "yes" }))
        }
    }
    Process {
        id: vpnToggleProc
        stderr: StdioCollector { id: vpnErr }
        onExited: code => { service.vpnBusy = ""; service.vpnError = code ? vpnErr.text.trim() : ""; service.refreshVpns() }
    }
    property string vpnError: ""
    Binding { target: service.wifiDevice; property: "scannerEnabled"; value: service.active; when: service.wifiDevice !== null }
    Connections { target: service.wifiDevice; function onConnectedChanged() { Qt.callLater(service.refreshActive) } function onStateChanged() { Qt.callLater(service.refreshActive) } }
    Connections { target: service.wiredDevice; function onConnectedChanged() { Qt.callLater(service.refreshActive) } function onStateChanged() { Qt.callLater(service.refreshActive) } }
    Process {
        id: scanProc
        command: ["python3", Paths.local(Qt.resolvedUrl("net.py")), "scan"]
        stdout: StdioCollector { id: scanOut }
        onExited: code => {
            service.wifiRescanning = false
            if (!code) try { var map = {}; for (var row of JSON.parse(scanOut.text.trim() || "[]")) map[row.ssid] = row; service.scanBySsid = map } catch (e) {}
        }
    }
    Process {
        id: activeProc
        command: ["python3", Paths.local(Qt.resolvedUrl("net.py")), "active"]
        stdout: StdioCollector { id: activeOut }
        onExited: code => { if (!code) try { service.activeInfo = JSON.parse(activeOut.text.trim() || "{}") } catch (e) {} }
    }
    Process {
        id: connsProc
        command: ["python3", Paths.local(Qt.resolvedUrl("net.py")), "conns"]
        stdout: StdioCollector { id: connsOut }
        onExited: code => { if (!code) try { service.connList = JSON.parse(connsOut.text.trim() || "[]") } catch (e) {} }
    }
}
