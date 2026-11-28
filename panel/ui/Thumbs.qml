import QtQuick
import "../../common"
Column {
    id: root
    property var b: ({ items: [] })
    property int blockIndex: 0
    property var page
    function itemAt(index) { return thumbRepeater.itemAt(index) }
    spacing: Theme.s(8)
    Text { text: (root.b.title || "").toUpperCase(); font.pixelSize: Theme.s(10); font.bold: true; font.letterSpacing: Theme.s(1); color: Theme.muted; height: Theme.s(22); verticalAlignment: Text.AlignVCenter }
    Grid { id: grid; columns: 3; spacing: Theme.s(10); readonly property real cell: (root.width - spacing * 2) / 3
        Repeater { id: thumbRepeater; model: root.visible ? (root.b.items || []).length : 0
            Rectangle {
                readonly property var modelData: root.b.items[index]
                required property int index
                width: grid.cell; height: grid.cell * 0.62; radius: Theme.s(12); color: Theme.surface; clip: true
                property string missingFor: ""
                readonly property bool thumbMissing: missingFor !== "" && missingFor === modelData.path
                Image {
                    anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true
                    // Fixed, not tied to the tile: a UI-scale change would otherwise re-decode every thumbnail.
                    sourceSize.width: 512
                    smooth: true; mipmap: true
                    readonly property string file: modelData.thumb && !parent.thumbMissing ? modelData.thumb : (modelData.path || "")
                    source: file ? (file.startsWith("/") ? "file://" + file : file) : ""
                    onStatusChanged: if (status === Image.Error && modelData.thumb && !parent.thumbMissing) {
                        parent.missingFor = modelData.path
                        if (root.b.onMissingThumb) root.b.onMissingThumb(modelData)
                    }
                }
                Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: Theme.s(26); color: Qt.alpha(Theme.bg, 0.75)
                    Text { x: Theme.s(10); anchors.verticalCenter: parent.verticalCenter; text: modelData.name || ""; font.pixelSize: Theme.s(10); color: Theme.text }
                }
                Rectangle { anchors.fill: parent; radius: parent.radius; color: "transparent"; border.width: modelData.current || root.page.isSelected(root.blockIndex, index) ? Theme.s(2) : 0; border.color: Theme.accent }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { root.page.select(root.blockIndex, index, parent); root.page.activateItem(root.b, modelData) } }
            }
        }
    }
}
