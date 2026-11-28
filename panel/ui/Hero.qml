import QtQuick
import "../../common"
Rectangle {
    id: root
    property var b: ({})
    readonly property bool interactive: !!(b.onDetails || b.onToggle)
    readonly property bool expanded: !!b.expanded && (b.facts || []).length > 0
    height: head.height + (expanded ? facts.height + Theme.s(14) : 0)
    radius: Theme.s(14)
    color: Qt.alpha(Theme.accentDim, hover.hovered && interactive ? 0.32 : 0.22)
    clip: true
    HoverHandler { id: hover }
    MouseArea {
        anchors.fill: parent
        enabled: root.interactive
        cursorShape: Qt.PointingHandCursor
        onClicked: if (root.b.onToggle) root.b.onToggle()
        onDoubleClicked: if (root.b.onDetails) root.b.onDetails()
    }
    Item {
        id: head
        width: parent.width; height: Theme.s(76)
        IconButton {
            id: back
            visible: !!root.b.onBack
            x: Theme.s(10); anchors.verticalCenter: parent.verticalCenter
            width: visible ? Theme.s(36) : 0; height: Theme.s(36)
            icon: "arrow-left"; tint: Theme.text
            onClicked: root.b.onBack()
        }
        Rectangle { id: badge; x: back.visible ? back.x + back.width + Theme.s(8) : Theme.s(16); anchors.verticalCenter: parent.verticalCenter; width: Theme.s(44); height: width; radius: Theme.s(12); color: Qt.alpha(Theme.accent, 0.18)
            Icon { anchors.centerIn: parent; name: root.b.icon || ""; color: Theme.accent; size: Theme.s(22) }
        }
        Column { anchors.left: badge.right; anchors.leftMargin: Theme.s(14); anchors.right: chips.left; anchors.rightMargin: Theme.s(12); anchors.verticalCenter: parent.verticalCenter; spacing: Theme.s(3)
            Text { width: parent.width; elide: Text.ElideRight; text: root.b.title || ""; font.pixelSize: Theme.s(15); font.bold: true; color: Theme.text }
            Text { width: parent.width; elide: Text.ElideRight; text: root.b.sub || ""; font.pixelSize: Theme.s(11); color: Theme.dim }
        }
        Row { id: chips; anchors.right: expander.left; anchors.rightMargin: Theme.s(12); anchors.verticalCenter: parent.verticalCenter; spacing: Theme.s(6)
            Repeater { model: root.b.chips || []; Chip { required property var modelData; label: modelData.label || ""; tint: modelData.tone === "ok" ? Theme.ok : modelData.tone === "warn" ? Theme.warn : modelData.tone === "danger" ? Theme.danger : Theme.accent } }
            Rectangle {
                visible: !!root.b.button
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(Theme.s(84), heroButtonText.implicitWidth + Theme.s(28)); height: Theme.s(30); radius: Theme.s(8)
                color: root.b.button && root.b.button.busy ? Theme.surfaceAlt : heroButtonHover.hovered ? Theme.accent : Theme.accentDim
                Text { id: heroButtonText; anchors.centerIn: parent; text: root.b.button ? root.b.button.label : ""; font.pixelSize: Theme.s(11); font.bold: true; color: Theme.text }
                HoverHandler { id: heroButtonHover }
                MouseArea { anchors.fill: parent; enabled: !!root.b.button && !root.b.button.busy; cursorShape: Qt.PointingHandCursor; onClicked: root.b.button.onClick() }
            }
        }
        Icon {
            id: expander
            visible: !!root.b.onToggle
            anchors.right: heroSettings.visible ? heroSettings.left : parent.right
            anchors.rightMargin: heroSettings.visible ? Theme.s(4) : Theme.s(16)
            anchors.verticalCenter: parent.verticalCenter
            size: visible ? Theme.s(16) : 0
            name: root.expanded ? "chevron-up" : "chevron-down"
        }
        IconButton {
            id: heroSettings
            visible: !!root.b.onDetails
            opacity: hover.hovered ? 1 : 0
            anchors.right: parent.right; anchors.rightMargin: Theme.s(8); anchors.verticalCenter: parent.verticalCenter
            icon: "settings"
            onClicked: root.b.onDetails()
        }
    }
    Grid {
        id: facts
        visible: root.expanded
        anchors.top: head.bottom
        x: Theme.s(16); width: parent.width - Theme.s(32)
        columns: 2; columnSpacing: Theme.s(16); rowSpacing: Theme.s(6)
        Repeater {
            model: root.expanded ? root.b.facts : []
            TextEdit {
                required property var modelData
                required property int index
                width: index % 2 === 0 ? Theme.s(110) : facts.width - Theme.s(110) - facts.columnSpacing
                readOnly: true
                selectByMouse: index % 2 === 1
                selectionColor: Theme.accentDim
                selectedTextColor: Theme.text
                wrapMode: TextEdit.WrapAnywhere
                text: modelData
                font.family: index % 2 === 0 ? font.family : Theme.mono
                font.pixelSize: Theme.s(11)
                color: index % 2 === 0 ? Theme.muted : Theme.text
            }
        }
    }
}
