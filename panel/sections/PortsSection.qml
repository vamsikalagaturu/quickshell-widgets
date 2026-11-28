import QtQuick
import "../ui" as UI
import "../services/ports" as Ports

Item {
    id: root
    implicitHeight: page.implicitHeight
    property alias query: page.query
    readonly property int matchCount: page.entries.filter(entry => !entry.item.placeholder).length
    readonly property alias selectedIndex: page.selectedIndex
    signal closeRequested()
    signal ensureVisible(var item)
    function reset() { page.reset(); if (Ports.PortsService.pendingOwner === "section") Ports.PortsService.cancelStop() }
    function selectFirstMatch() { page.selectFirstMatch() }
    function handleKey(event) {
        if (Ports.PortsService.pendingOwner === "section" && event.key === Qt.Key_Escape) {
            Ports.PortsService.cancelStop()
            return true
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
            if (confirming) {
                return { id: String(server.pid), icon: "server", title: (hard ? "Force kill " : "Stop ") + title + "?",
                    sub: hard ? "Still listening 5 seconds after SIGTERM" : sub,
                    trail: "buttons", buttons: [{ icon: "check", action: "confirm" }, { icon: "x", action: "cancel" }],
                    activate: () => service.confirmStop(),
                    button: action => { if (action === "confirm") service.confirmStop(); else service.cancelStop() } }
            }
            return { id: String(server.pid), icon: "server", title: title, sub: sub, trail: "buttons",
                buttons: (server.browsable ? [{ icon: "external-link", action: "open" }] : []).concat([{ icon: "square", action: "stop" }]),
                activate: () => service.activateServer(server),
                button: action => { if (action === "open") service.openServer(server); else service.askStop(server, "section") } }
        })
        if (!rows.length) rows.push({ title: service.scanned ? "Nothing is listening." : "Looking…", trail: "none", placeholder: true })
        if (service.errorText || service.refusalText) rows.push({ title: service.refusalText ? "Nothing was stopped: " + service.refusalText : service.errorText, trail: "none", placeholder: true })
        return [{ type: "group", title: "Listening", action: "Rescan", onAction: () => service.scan(), rows: rows }]
    }
    }
}
