import QtQuick
import "../../common"
Column {
    id: root
    property var b: ({ rows: [] })
    property int blockIndex: 0
    property var page
    function itemAt(index) { var wrapper = rowRepeater.itemAt(index); return wrapper ? wrapper.rowItem : null }
    spacing: Theme.s(8)
    Item {
        visible: !!root.b.title || root.b.toggle !== undefined || !!root.b.action
        width: parent.width; height: visible ? Theme.s(22) : 0
        Text { anchors.verticalCenter: parent.verticalCenter; text: (root.b.title || "").toUpperCase(); font.pixelSize: Theme.s(10); font.bold: true; font.letterSpacing: Theme.s(1); color: Theme.muted }
        Row {
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.s(14)
            Spinner { running: !!(root.b.busy || root.b.actionBusy); anchors.verticalCenter: parent.verticalCenter }
            Text { visible: !!root.b.action; anchors.verticalCenter: parent.verticalCenter; text: root.b.action || ""; font.pixelSize: Theme.s(11); color: root.b.actionBusy ? Theme.muted : Theme.accent
                MouseArea { anchors.fill: parent; anchors.margins: -Theme.s(6); cursorShape: Qt.PointingHandCursor; onClicked: { if (root.b.onAction) root.b.onAction() } }
            }
            Toggle { visible: root.b.toggle !== undefined; checked: !!root.b.toggle; anchors.verticalCenter: parent.verticalCenter; onToggled: { if (root.b.onToggled) root.b.onToggled() } }
        }
    }
    Rectangle {
        width: parent.width; height: rows.height; radius: Theme.s(12); color: Theme.surface
        Column {
            id: rows; width: parent.width
            Repeater {
                id: rowRepeater
                model: (root.b.rows || []).length
                Column {
                    readonly property var modelData: root.b.rows[index]
                    required property int index
                    property alias rowItem: rowItem
                    width: rows.width
                    Rectangle { visible: index > 0; x: Theme.s(46); width: parent.width - x - Theme.s(14); height: visible ? Theme.s(1) : 0; color: Qt.alpha(Theme.line, 0.6) }
                    RowItem { id: rowItem; width: parent.width; r: modelData; reserveDetails: (root.b.rows || []).some(row => !!row.details); selected: root.page.isSelected(root.blockIndex, index); onSelectedByMouse: root.page.select(root.blockIndex, index, rowItem) }
                }
            }
        }
    }
}
