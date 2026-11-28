import QtQuick
import "../ui" as UI
import "../../usage" as Usage

UI.SectionPage {
    sectionName: "AI Usage"
    blocks: {
        var result = []
        for (var group of Usage.UsageService.groups) {
            var tool = group.title.charAt(0).toUpperCase() + group.title.slice(1)
            var items = group.rows.map(row => ({
                icon: "gauge", label: row.label === "7d" ? "Week" : row.label,
                value: String(row.pct), unit: "%", sub: row.reset ? "Resets " + row.reset : "Reset time unavailable",
                level: row.pct / 100 }))
            if (items.length)
                result.push({ type: "stats", title: tool, items: items,
                              action: result.length ? "" : "Refresh", onAction: () => Usage.UsageService.refresh(true) })
        }
        return result
    }
}
