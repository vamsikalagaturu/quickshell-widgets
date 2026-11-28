import QtQuick
import "../ui" as UI
import "../services/displays" as Displays

UI.SectionPage {
    id: root
    sectionName: "Displays"
    property var service: Displays.DisplaysService
    onVisibleChanged: if (visible) service.refresh()

    blocks: {
        var s = service
        var monitorRows = s.monitors.map(m => {
            var mode = m.width + "×" + m.height + " @ " + Math.round(m.refreshRate) + " Hz"
            var sub = [[m.make, m.model].filter(Boolean).join(" "), m.disabled ? "" : mode,
                       m.disabled ? "" : "scale " + Number(m.scale).toFixed(2).replace(/\.?0+$/, "")].filter(Boolean).join(" · ")
            return { id: "monitor-" + m.name, icon: m.name.indexOf("eDP") === 0 ? "laptop" : "monitor",
                     title: m.name, sub: sub, active: m.focused,
                     trail: "chip", value: m.disabled ? "Off" : m.focused ? "Focused" : "On",
                     tone: m.disabled ? "warn" : "ok" }
        })
        if (!monitorRows.length) monitorRows.push({ title: "Reading monitors…", trail: "none" })

        var profile = s.activeProfile || "unknown"
        var layoutRows = [
            { id: "profile", icon: "layers", title: "Active profile", sub: s.daemonRunning ? "hyprmoncfg daemon running" : "hyprmoncfg daemon not running",
              trail: "chip", value: profile, tone: s.daemonRunning ? "accent" : "warn" },
            { id: "arrange", icon: "monitor-cog", title: "Arrange displays",
              sub: s.recommendedProfile ? "Recommended profile: " + s.recommendedProfile : "Profiles, positions and scale in hyprmoncfg",
              trail: "button", value: "Open hyprmoncfg",
              activate: () => { s.openArranger(); root.dismissRequested() } }
        ]

        var out = [
            { type: "group", title: "Monitors", rows: monitorRows },
            { type: "group", title: "Layout", rows: layoutRows }
        ]
        if (s.brightness >= 0)
            out.push({ type: "group", title: "Brightness", rows: [
                { id: "brightness", icon: "sun", title: "Built-in display", trail: "slider", level: s.brightness,
                  setLevel: v => s.setBrightness(v), adjust: d => s.setBrightness(s.brightness + d * 0.05) } ] })
        return out
    }
}
