import QtQuick
import "../../common"
import "../ui" as UI

UI.SectionPage {
    sectionName: "Appearance"
    readonly property var scales: [1, 1.25, 1.5, 1.75, 2]

    blocks: {
        var i = scales.indexOf(Theme.scale)
        return [{ type: "group", title: "Interface", rows: [
            { id: "scale", icon: "scaling", title: "UI scale", sub: "Every widget and this panel resize immediately",
              trail: "choice", value: Math.round(Theme.scale * 100) + "%",
              adjust: d => Theme.setScale(scales[Math.max(0, Math.min(scales.length - 1, (i < 0 ? 2 : i) + d))]) },
            { id: "scale-reset", icon: "rotate-ccw", title: "Reset to default", sub: "150%", trail: "none",
              activate: () => Theme.setScale(1.5) }
        ] }]
    }
}
