import QtQuick
import Quickshell
import Quickshell.Services.UPower
import "../../common"
import "../ui" as UI

UI.SectionPage {
    id: root
    sectionName: "Power"
    property bool heroExpanded: false
    property string armed: ""
    Timer { id: disarm; interval: 4000; onTriggered: root.armed = "" }
    onVisibleChanged: { if (visible) Inhibitors.refresh(); else armed = "" }

    readonly property var battery: UPower.devices.values.find(d => d.isLaptopBattery) || null

    function duration(seconds) {
        if (!seconds || seconds <= 0) return ""
        var h = Math.floor(seconds / 3600), m = Math.round((seconds % 3600) / 60)
        return h ? h + " h " + m + " min" : m + " min"
    }
    function batteryIcon(b) {
        if (!b) return "plug"
        if (b.state === UPowerDeviceState.Charging) return "battery-charging"
        return b.percentage >= 0.8 ? "battery-full" : b.percentage >= 0.4 ? "battery-medium" : b.percentage >= 0.15 ? "battery-low" : "battery-warning"
    }
    function sessionRow(id, icon, title, sub, command, confirm) {
        var armedNow = armed === id
        return { id: id, icon: icon, title: armedNow ? title + "?" : title, sub: armedNow ? "Click again to confirm" : sub,
                 trail: armedNow ? "chip" : "none", value: "Confirm", tone: "danger",
                 activate: () => {
                     if (confirm && root.armed !== id) { root.armed = id; disarm.restart(); return }
                     root.armed = ""
                     root.dismissRequested()
                     Quickshell.execDetached(command)
                 } }
    }

    blocks: {
        var b = battery
        var out = []
        if (b) {
            var pct = Math.round(b.percentage * 100)
            var charging = b.state === UPowerDeviceState.Charging
            var full = b.state === UPowerDeviceState.FullyCharged
            var status = charging ? "Charging" + (duration(b.timeToFull) ? " · full in " + duration(b.timeToFull) : "")
                       : full ? "Fully charged"
                       : duration(b.timeToEmpty) ? duration(b.timeToEmpty) + " left" : "On battery"
            var rate = b.changeRate > 0 ? b.changeRate.toFixed(1) + " W" : ""
            var health = b.healthSupported ? Math.round(b.healthPercentage) : -1
            out.push({ type: "hero", icon: batteryIcon(b), title: pct + "% · " + status,
                sub: [UPower.onBattery ? "On battery" : "Plugged in", rate ? (charging ? "charging at " : "drawing ") + rate : ""].filter(Boolean).join(" · "),
                chips: health >= 0 ? [{ label: "Health " + health + "%", tone: health < 80 ? "warn" : "ok" }] : [],
                facts: ["Energy", b.energy.toFixed(1) + " / " + b.energyCapacity.toFixed(1) + " Wh",
                        "Health", health >= 0 ? b.healthPercentage.toFixed(1) + "% of design capacity" : "not reported",
                        "Rate", rate || "0 W",
                        "Time to empty", duration(b.timeToEmpty) || "—",
                        "Time to full", duration(b.timeToFull) || "—"],
                expanded: heroExpanded, onToggle: () => root.heroExpanded = !root.heroExpanded })
        } else {
            out.push({ type: "hero", icon: "plug", title: "No battery", sub: UPower.onBattery ? "On battery" : "On AC power" })
        }

        var profiles = [
            { icon: "leaf", label: "Power saver", sub: "Longer battery", profile: PowerProfile.PowerSaver },
            { icon: "scale", label: "Balanced", sub: "Default", profile: PowerProfile.Balanced }
        ]
        if (PowerProfiles.hasPerformanceProfile)
            profiles.push({ icon: "rocket", label: "Performance", sub: "Faster, hotter", profile: PowerProfile.Performance })
        out.push({ type: "tiles", title: "Power profile",
            note: PowerProfiles.degradationReason !== PerformanceDegradationReason.None ? "performance limited" : "",
            items: profiles.map(p => ({ icon: p.icon, label: p.label, sub: p.sub, on: PowerProfiles.profile === p.profile,
                                        activate: () => PowerProfiles.profile = p.profile })) })

        out.push({ type: "group", title: "Stay on", rows: [
            { id: "idle", icon: "coffee", title: "Keep screen on", sub: "No idle dim or lock", trail: "toggle",
              on: Inhibitors.idleAwake, toggle: () => Inhibitors.setIdleAwake(!Inhibitors.idleAwake) },
            { id: "lid", icon: "laptop", title: "Stay awake with lid closed", sub: "Closing the lid won't suspend", trail: "toggle",
              on: Inhibitors.lidAwake, toggle: () => Inhibitors.setLidAwake(!Inhibitors.lidAwake) }
        ] })

        out.push({ type: "group", title: "Session", rows: [
            sessionRow("lock", "lock", "Lock", "Lock the screen", ["loginctl", "lock-session"], false),
            sessionRow("suspend", "moon", "Suspend", "Sleep until you wake it", ["systemctl", "suspend"], false),
            sessionRow("reboot", "rotate-ccw", "Reboot", "Restart the computer", ["systemctl", "reboot"], true),
            sessionRow("poweroff", "power", "Shut down", "Power off the computer", ["systemctl", "poweroff"], true)
        ] })
        return out
    }
}
