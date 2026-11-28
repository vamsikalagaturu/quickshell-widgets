import QtQuick
import "../../common"
Column {
    id: root
    property var b: ({ items: [] })
    readonly property bool hasHeader: !!(b.title || b.action)
    spacing: Theme.s(8)
    Item {
        visible: root.hasHeader
        width: parent.width; height: visible ? Theme.s(22) : 0
        Row {
            anchors.verticalCenter: parent.verticalCenter; spacing: Theme.s(10)
            Text { text: (root.b.title || "").toUpperCase(); font.pixelSize: Theme.s(10); font.bold: true; font.letterSpacing: Theme.s(1); color: Theme.muted }
            Text { text: root.b.note || ""; font.pixelSize: Theme.s(10); color: root.b.noteTone === "danger" ? Theme.danger : Theme.muted }
        }
        Text {
            visible: !!root.b.action
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            text: root.b.action || ""; font.pixelSize: Theme.s(11); font.bold: true; color: Theme.accent
            MouseArea { anchors.fill: parent; anchors.margins: -Theme.s(6); cursorShape: Qt.PointingHandCursor; onClicked: if (root.b.onAction) root.b.onAction() }
        }
    }
    Row {
        id: cards
        width: parent.width
        spacing: Theme.s(10)
        Repeater { model: (root.b.items || []).length
            Rectangle {
                required property int index
                readonly property var modelData: root.b.items[index]
                width: (cards.width - cards.spacing * (root.b.items.length - 1)) / root.b.items.length; height: Theme.s(112); radius: Theme.s(14)
                color: modelData.active ? Qt.alpha(Theme.accentDim, 0.35) : Theme.surface
                Row { x: Theme.s(14); y: Theme.s(12); spacing: Theme.s(8)
                    Icon { anchors.verticalCenter: parent.verticalCenter; name: modelData.icon || ""; size: Theme.s(14); color: modelData.active ? Theme.accent : Theme.muted }
                    Text { text: (modelData.label || "").toUpperCase(); font.pixelSize: Theme.s(10); font.bold: true; font.letterSpacing: Theme.s(1); color: Theme.muted; anchors.verticalCenter: parent.verticalCenter }
                }
                Row { x: Theme.s(14); y: Theme.s(34); spacing: Theme.s(6)
                    Text { id: big; text: modelData.value || ""; font.pixelSize: Theme.s(24); font.bold: true; color: Theme.text }
                    Text { anchors.baseline: big.baseline; text: modelData.unit || ""; font.pixelSize: Theme.s(11); color: Theme.muted }
                }
                Column { x: Theme.s(14); width: parent.width - Theme.s(28); anchors.bottom: parent.bottom; anchors.bottomMargin: Theme.s(12); spacing: Theme.s(6)
                    Bar { visible: modelData.level !== undefined; width: parent.width; level: modelData.level || 0 }
                    Text { width: parent.width; elide: Text.ElideRight; text: modelData.sub || ""; font.pixelSize: Theme.s(10); color: Theme.muted }
                }
            }
        }
    }
}
