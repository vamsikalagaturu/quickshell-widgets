import QtQuick
import "../ui" as UI
import "../services/ports" as Ports

Item {
    id: root
    implicitHeight: page.implicitHeight
    property alias query: page.query
    readonly property int matchCount: page.entries.filter(entry => !entry.item.placeholder).length
    readonly property alias selectedIndex: page.selectedIndex
    property string copiedId: ""
    property string copiedUrl: ""
    Timer { id: copiedTimer; interval: 2000; onTriggered: root.copiedId = "" }
    function copyServer(server) {
        Ports.PortsService.copyServer(server)
        copiedId = String(server.pid) + ":" + server.startTime
        copiedUrl = Ports.PortsService.urlFor(server)
        copiedTimer.restart()
    }
    signal closeRequested()
    signal ensureVisible(var item)
    function reset() { page.reset(); if (Ports.PortsService.pendingOwner === "section") Ports.PortsService.cancelStop() }
    function selectFirstMatch() { page.selectFirstMatch() }
    function handleKey(event) {
        if (Ports.PortsService.pendingOwner === "section" && event.key === Qt.Key_Escape) {
            Ports.PortsService.cancelStop()
            return true
        }
        if (event.text === "c" && page.selectedIndex >= 0 && page.selectedIndex < page.entries.length) {
            var item = page.entries[page.selectedIndex].item
            if (item.copy) { item.copy(); return true }
        }
        return page.handleKey(event)
    }
    property bool serviceActive: false
    function syncActive() {
        if (visible === serviceActive) return
        serviceActive = visible
        if (serviceActive) Ports.PortsService.acquire(); else Ports.PortsService.release()
    }
    Component.onCompleted: syncActive()
    Component.onDestruction: if (serviceActive) Ports.PortsService.release()
    onVisibleChanged: syncActive()

    UI.SectionPage {
    id: page
    width: parent.width
    sectionName: "Ports"
    onCloseRequested: root.closeRequested()
    onEnsureVisible: item => root.ensureVisible(item)
    blocks: {
        var service = Ports.PortsService
        var pending = service.pendingServer
        var owner = service.pendingOwner
        var hard = service.pendingHard
        var rows = service.servers.map(server => {
            var confirming = pending && owner === "section" && pending.pid === server.pid && pending.startTime === server.startTime
            var title = server.ports.map(port => ":" + port).join(" ") + "  " + server.comm
            var sub = server.comm + (server.cwd ? " · " + server.cwd : "")
            if (root.copiedId === String(server.pid) + ":" + server.startTime) sub = "Copied " + root.copiedUrl
            if (confirming) {
                return { id: String(server.pid), icon: "server", title: (hard ? "Force kill " : "Stop ") + title + "?",
                    sub: hard ? "Still listening 5 seconds after SIGTERM" : sub,
                    trail: "buttons", buttons: [{ icon: "check", action: "confirm" }, { icon: "x", action: "cancel" }],
                    activate: () => service.confirmStop(),
                    button: action => { if (action === "confirm") service.confirmStop(); else service.cancelStop() } }
            }
            return { id: String(server.pid), icon: "server", title: title, sub: sub, trail: "buttons",
                buttons: (server.browsable ? [{ icon: "external-link", action: "open" }] : []).concat([{ icon: "copy", action: "copy" }, { icon: "square", action: "stop" }]),
                copy: () => root.copyServer(server),
                activate: () => { if (server.browsable) service.openServer(server); else root.copyServer(server) },
                button: action => { if (action === "open") service.openServer(server); else if (action === "copy") root.copyServer(server); else service.askStop(server, "section") } }
        })
        if (!rows.length) rows.push({ title: service.scanned ? "Nothing is listening." : "Looking…", trail: "none", placeholder: true })
        if (service.errorText || service.refusalText) rows.push({ title: service.refusalText ? "Nothing was stopped: " + service.refusalText : service.errorText, trail: "none", placeholder: true })
        return [{ type: "group", title: "Listening", action: "Rescan", onAction: () => service.scan(), rows: rows }]
    }
    }
}
