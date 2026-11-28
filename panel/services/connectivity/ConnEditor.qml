import QtQuick
import "../../../common"
import Quickshell.Io

// EAP settings are read-only and are never part of the apply flag list.
Item {
    id: editor

    property var loaded: null        // net.py show <uuid> result
    property var draft: null         // mutable copy being edited
    property bool reactivate: false
    property var editItems: []
    property string applyError: ""
    property string applyOk: ""
    readonly property bool ready: loaded !== null
    readonly property bool applying: applyProc.running

    signal failed(string message)

    function open(uuid) {
        applyError = ""
        applyOk = ""
        loaded = null
        draft = null
        editItems = []
        showProc.command = ["python3", Paths.local(Qt.resolvedUrl("net.py")), "show", uuid]
        showProc.running = true
    }

    function reload() {
        if (loaded) open(loaded.uuid)
    }

    function getDraft(item) {
        if (!draft) return ""
        if (item.group === "reactivate") return editor.reactivate
        // The apply button has no group in the net.py payload; views still
        // evaluate bindings for it, so this must resolve harmlessly.
        var g = draft[item.group]
        return g ? g[item.key] : ""
    }

    function setDraft(item, val) {
        if (item.group === "reactivate") { editor.reactivate = val; return }
        var d = draft
        d[item.group][item.key] = val
        draft = Object.assign({}, d)
    }

    function cycle(item, delta) {
        var opts = item.options
        var i = opts.indexOf(String(getDraft(item)))
        setDraft(item, opts[(i + delta + opts.length) % opts.length])
    }

    function optionLabel(item) {
        var v = String(getDraft(item))
        if (!item.labels) return v
        var i = item.options.indexOf(v)
        return i >= 0 ? item.labels[i] : v
    }

    function runItemAction(item) {
        if (item.kind === "toggle") setDraft(item, !getDraft(item))
        else if (item.kind === "seg") cycle(item, 1)
        else if (item.kind === "button" && item.key === "apply") doApply()
    }

    // "" means no heading: reactivate and the apply button are trailing
    // controls, not config groups.
    function groupLabel(g) {
        switch (g) {
            case "conn": return "CONNECTION"
            case "ipv4": return "IPv4"
            case "ipv6": return "IPv6"
            case "link": return "LINK"
            case "wifi": return "WI-FI"
            default: return ""
        }
    }

    function doApply() {
        if (!loaded) return
        applyError = ""
        applyOk = ""
        var args = ["apply", loaded.uuid].concat(buildApplyArgs())
        applyProc.command = ["python3", Paths.local(Qt.resolvedUrl("net.py"))].concat(args)
        applyProc.running = true
    }

    function buildApplyArgs() {
        var d = draft
        var args = []
        function push(flag, val) { if (val !== undefined && val !== null && String(val) !== "") args.push(flag, String(val)) }
        function pushBool(flag, val) { args.push(flag, val ? "true" : "false") }

        push("--ipv4-method", d.ipv4.method)
        push("--ipv4-addresses", d.ipv4.addresses)
        push("--ipv4-gateway", d.ipv4.gateway)
        push("--ipv4-dns", d.ipv4.dns)
        push("--ipv4-dns-search", d.ipv4.dns_search)
        pushBool("--ipv4-ignore-auto-dns", d.ipv4.ignore_auto_dns)
        push("--ipv4-route-metric", d.ipv4.route_metric)
        pushBool("--ipv4-never-default", d.ipv4.never_default)

        push("--ipv6-method", d.ipv6.method)
        push("--ipv6-addresses", d.ipv6.addresses)
        push("--ipv6-gateway", d.ipv6.gateway)
        push("--ipv6-dns", d.ipv6.dns)
        push("--ipv6-addr-gen-mode", d.ipv6.addr_gen_mode)
        push("--ipv6-privacy", d.ipv6.ip6_privacy)

        pushBool("--autoconnect", d.conn.autoconnect)
        push("--priority", d.conn.priority)
        push("--metered", d.conn.metered)
        push("--zone", d.conn.zone)

        push("--mtu", d.link.mtu)
        push("--cloned-mac", d.link.cloned_mac)

        if (loaded.type === "wifi" && d.wifi) {
            pushBool("--hidden", d.wifi.hidden)
            push("--bssid", d.wifi.bssid)
            push("--band", d.wifi.band)
            push("--channel", d.wifi.channel)
            push("--powersave", d.wifi.powersave)
        }

        if (editor.reactivate) args.push("--reactivate")
        return args
    }

    function rebuildEditItems() {
        if (!draft) { editItems = []; return }
        var items = []
        items.push({ group: "conn", key: "autoconnect", kind: "toggle", label: "Autoconnect" })
        items.push({ group: "conn", key: "priority", kind: "field", label: "Priority", numeric: true })
        items.push({ group: "conn", key: "metered", kind: "seg", label: "Metered", options: ["auto", "yes", "no"] })
        items.push({ group: "conn", key: "zone", kind: "field", label: "Firewall zone" })

        items.push({ group: "ipv4", key: "method", kind: "seg", label: "IPv4 method", options: ["auto", "manual", "link-local", "shared", "disabled"] })
        items.push({ group: "ipv4", key: "addresses", kind: "field", label: "IPv4 addresses" })
        items.push({ group: "ipv4", key: "gateway", kind: "field", label: "IPv4 gateway" })
        items.push({ group: "ipv4", key: "dns", kind: "field", label: "IPv4 DNS" })
        items.push({ group: "ipv4", key: "dns_search", kind: "field", label: "IPv4 DNS search" })
        items.push({ group: "ipv4", key: "ignore_auto_dns", kind: "toggle", label: "Ignore auto DNS" })
        items.push({ group: "ipv4", key: "route_metric", kind: "field", label: "Route metric", numeric: true })
        items.push({ group: "ipv4", key: "never_default", kind: "toggle", label: "Never default route" })

        items.push({ group: "ipv6", key: "method", kind: "seg", label: "IPv6 method", options: ["auto", "manual", "link-local", "ignore", "disabled"] })
        items.push({ group: "ipv6", key: "addresses", kind: "field", label: "IPv6 addresses" })
        items.push({ group: "ipv6", key: "gateway", kind: "field", label: "IPv6 gateway" })
        items.push({ group: "ipv6", key: "dns", kind: "field", label: "IPv6 DNS" })
        items.push({ group: "ipv6", key: "addr_gen_mode", kind: "seg", label: "IPv6 addr-gen", options: ["default", "stable-privacy", "eui64"] })
        items.push({ group: "ipv6", key: "ip6_privacy", kind: "seg", label: "IPv6 privacy", options: ["-1", "0", "1", "2"], labels: ["default", "disabled", "enabled", "prefer"] })

        items.push({ group: "link", key: "mtu", kind: "field", label: "MTU", numeric: true })
        items.push({ group: "link", key: "cloned_mac", kind: "field", label: "Cloned MAC" })

        if (loaded && loaded.type === "wifi") {
            items.push({ group: "wifi", key: "hidden", kind: "toggle", label: "Hidden SSID" })
            items.push({ group: "wifi", key: "bssid", kind: "field", label: "BSSID" })
            items.push({ group: "wifi", key: "band", kind: "seg", label: "Band", options: ["", "a", "bg"], labels: ["auto", "5GHz", "2.4GHz"] })
            items.push({ group: "wifi", key: "channel", kind: "field", label: "Channel", numeric: true })
            items.push({ group: "wifi", key: "powersave", kind: "seg", label: "Powersave", options: ["default", "enable", "disable", "ignore"] })
        }

        items.push({ group: "reactivate", key: "reactivate", kind: "toggle", label: "Reactivate after apply" })
        items.push({ group: "action", key: "apply", kind: "button", label: "Apply" })

        editItems = items
    }

    Process {
        id: showProc
        stdout: StdioCollector { id: showOut }
        stderr: StdioCollector { id: showErr }
        onExited: code => {
            if (code === 0) {
                try {
                    var obj = JSON.parse(showOut.text.trim())
                    editor.loaded = obj
                    editor.draft = JSON.parse(JSON.stringify(obj))
                    editor.reactivate = false
                    editor.rebuildEditItems()
                } catch (e) {
                    editor.failed("bad response from net.py")
                }
            } else {
                editor.failed(showErr.text.trim() || "failed to load connection")
            }
        }
    }

    Process {
        id: applyProc
        stdout: StdioCollector {}
        stderr: StdioCollector { id: applyErr }
        onExited: code => {
            if (code === 0) {
                editor.applyOk = "applied"
                editor.applyError = ""
            } else {
                editor.applyError = applyErr.text.trim() || "apply failed"
            }
        }
    }
}
