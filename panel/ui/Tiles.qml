import QtQuick
import "../../common"
Column {
    id: root
    property var b: ({ items: [] })
    property int blockIndex: 0
    property var page
    readonly property bool hasHeader: !!(b.title || b.note || b.action)
    function itemAt(index) { return tileRepeater.itemAt(index) }
    function toneColor(tone) { return tone === "danger" ? Theme.danger : tone === "warn" ? Theme.warn : tone === "ok" ? Theme.ok : Theme.muted }
    spacing: Theme.s(8)
    Item {
        visible: root.hasHeader
        width: parent.width; height: visible ? Theme.s(22) : 0
        Row {
            anchors.verticalCenter: parent.verticalCenter; spacing: Theme.s(10)
            Text { text: (root.b.title || "").toUpperCase(); font.pixelSize: Theme.s(10); font.bold: true; font.letterSpacing: Theme.s(1); color: Theme.muted }
            Text { text: root.b.note || ""; font.pixelSize: Theme.s(10); color: root.b.noteTone === "danger" ? Theme.danger : Theme.muted }
        }
        Row {
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: Theme.s(14)
            Spinner { running: !!root.b.busy; anchors.verticalCenter: parent.verticalCenter }
            Text {
                visible: !!root.b.action; anchors.verticalCenter: parent.verticalCenter
                text: root.b.action || ""; font.pixelSize: Theme.s(11); color: root.b.busy ? Theme.muted : Theme.accent
                MouseArea { anchors.fill: parent; anchors.margins: -Theme.s(6); cursorShape: Qt.PointingHandCursor; onClicked: if (root.b.onAction) root.b.onAction() }
            }
            IconButton {
                visible: !!root.b.onSettings; anchors.verticalCenter: parent.verticalCenter
                width: Theme.s(26); height: Theme.s(26); icon: "settings"
                onClicked: root.b.onSettings()
            }
        }
    }
    Row {
        id: row
        width: parent.width
        spacing: Theme.s(10)
        Repeater { id: tileRepeater; model: (root.b.items || []).length
            Rectangle {
                required property int index
                readonly property var modelData: root.b.items[index]
                width: (row.width - row.spacing * (root.b.items.length - 1)) / root.b.items.length; height: Theme.s(78); radius: Theme.s(14)
                color: modelData.on ? Qt.alpha(Theme.accentDim, 0.55) : Theme.surface
                border.width: root.page.isSelected(root.blockIndex, index) ? Theme.s(2) : 0; border.color: Theme.accent
                Icon { x: Theme.s(14); y: Theme.s(12); name: modelData.icon || ""; size: Theme.s(20)
                       color: modelData.tone ? root.toneColor(modelData.tone) : modelData.on ? Theme.text : Theme.muted }
                Text { anchors.right: parent.right; anchors.rightMargin: Theme.s(14); y: Theme.s(8); visible: modelData.value !== undefined
                       text: modelData.value !== undefined ? String(modelData.value) : ""; font.pixelSize: Theme.s(22); font.bold: true; color: Theme.text }
                Column { x: Theme.s(14); anchors.bottom: parent.bottom; anchors.bottomMargin: Theme.s(10); width: parent.width - Theme.s(28)
                    Text { text: modelData.label || ""; font.pixelSize: Theme.s(12); font.bold: true; color: Theme.text }
                    Text { width: parent.width; elide: Text.ElideRight; text: modelData.sub || ""; font.pixelSize: Theme.s(10)
                           color: modelData.tone ? root.toneColor(modelData.tone) : modelData.on ? Theme.dim : Theme.muted }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { root.page.select(root.blockIndex, index, parent); root.page.activateItem(root.b, modelData) } }
            }
        }
    }
}
