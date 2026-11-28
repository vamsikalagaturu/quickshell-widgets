import QtQuick
import "../../common"
Rectangle {
    id: root
    property var b: ({ items: [] })
    property int blockIndex: 0
    property var page
    function itemAt(index) { return tabRepeater.itemAt(index) }
    height: Theme.s(36); radius: Theme.s(10); color: Theme.surface
    Row {
        id: row
        anchors.fill: parent; anchors.margins: Theme.s(3)
        spacing: Theme.s(3)
        Repeater {
            id: tabRepeater
            model: (root.b.items || []).length
            Rectangle {
                required property int index
                readonly property var modelData: root.b.items[index]
                readonly property bool current: modelData.id === root.b.current
                width: (row.width - row.spacing * (root.b.items.length - 1)) / root.b.items.length; height: row.height
                radius: Theme.s(8)
                color: current ? Qt.alpha(Theme.accentDim, 0.55) : hover.hovered ? Theme.surfaceAlt : "transparent"
                border.width: root.page.isSelected(root.blockIndex, index) ? Theme.s(2) : 0; border.color: Theme.accent
                Row {
                    anchors.centerIn: parent; spacing: Theme.s(6)
                    Icon { anchors.verticalCenter: parent.verticalCenter; name: modelData.icon || ""; size: Theme.s(14); visible: !!modelData.icon
                           color: current ? Theme.text : Theme.muted }
                    Text { anchors.verticalCenter: parent.verticalCenter; text: modelData.label || ""; font.pixelSize: Theme.s(11)
                           font.bold: current; color: current ? Theme.text : Theme.dim }
                    Text { anchors.verticalCenter: parent.verticalCenter; visible: modelData.count !== undefined; text: String(modelData.count)
                           font.pixelSize: Theme.s(10); color: Theme.muted }
                }
                HoverHandler { id: hover }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: { root.page.select(root.blockIndex, index, parent); root.page.activateItem(root.b, modelData) } }
            }
        }
    }
}
