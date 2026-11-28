import QtQuick
import "../../common"
Item {
    id: root
    property var r: ({})
    property bool selected: false
    signal selectedByMouse()
    height: Theme.s(r.sub ? 52 : 44)

    readonly property bool hasDetails: !!r.details
    property bool reserveDetails: hasDetails
    HoverHandler { id: rowHover }

    function beginEdit() {
        if (r.trail !== "field") return false
        input.forceActiveFocus()
        input.selectAll()
        return true
    }
    function endEdit() {
        var p = root.parent
        while (p && p.objectName !== "panelKeys") p = p.parent
        if (p) p.forceActiveFocus()
    }
    function trailClicked() {
        root.selectedByMouse()
        if (root.r.activate) root.r.activate()
    }

    Rectangle { anchors.fill: parent; radius: Theme.s(10); color: root.selected ? Qt.alpha(Theme.accent, 0.13) : "transparent" }
    MouseArea {
        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
        onClicked: {
            root.selectedByMouse()
            if (root.r.trail === "field") root.beginEdit()
            else if (root.r.trail === "toggle" && root.r.toggle) root.r.toggle()
            else if (root.r.trail === "choice" && root.r.adjust) root.r.adjust(1)
            else if (!root.hasDetails && root.r.activate) root.r.activate()
        }
        onDoubleClicked: if (root.hasDetails) root.r.details()
    }
    Item {
        id: lead
        x: Theme.s(14); anchors.verticalCenter: parent.verticalCenter; width: Theme.s(20); height: width
        Icon { anchors.centerIn: parent; name: root.r.icon || ""; color: root.r.active ? Theme.accent : Theme.muted }
    }
    Column {
        anchors.left: lead.right; anchors.leftMargin: Theme.s(12); anchors.right: trail.left; anchors.rightMargin: Theme.s(12); anchors.verticalCenter: parent.verticalCenter; spacing: Theme.s(2)
        Text { width: parent.width; elide: Text.ElideRight; text: root.r.title || ""; font.pixelSize: Theme.s(12); color: Theme.text; font.bold: !!root.r.active }
        Text { visible: !!root.r.sub; width: parent.width; elide: Text.ElideRight; text: root.r.sub || ""; font.pixelSize: Theme.s(10); color: root.r.subTone === "danger" ? Theme.danger : Theme.muted }
    }
    IconButton {
        id: settingsButton
        visible: root.reserveDetails
        enabled: root.hasDetails
        opacity: root.hasDetails && (rowHover.hovered || root.selected) ? 1 : 0
        anchors.right: parent.right; anchors.rightMargin: Theme.s(8); anchors.verticalCenter: parent.verticalCenter
        icon: "settings"
        onClicked: { root.selectedByMouse(); root.r.details() }
    }
    Item {
        id: trail
        anchors.right: settingsButton.visible ? settingsButton.left : parent.right
        anchors.rightMargin: settingsButton.visible ? Theme.s(4) : Theme.s(14)
        anchors.verticalCenter: parent.verticalCenter
        width: root.r.trail === "slider" ? Theme.s(root.r.muted !== undefined ? 298 : 260)
             : root.r.trail === "field" ? Theme.s(260)
             : root.r.trail === "choice" ? Theme.s(170)
             : root.r.trail === "buttons" ? (root.r.buttons || []).length * Theme.s(32) : Theme.s(110)
        height: Theme.s(30)
        Text {
            visible: root.r.trail === "value"; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            text: root.r.value || ""; font.pixelSize: Theme.s(11); color: root.hasDetails && root.r.activate ? Theme.accent : Theme.muted
            MouseArea { anchors.fill: parent; enabled: root.hasDetails && !!root.r.activate; cursorShape: Qt.PointingHandCursor; onClicked: root.trailClicked() }
        }
        Toggle { visible: root.r.trail === "toggle"; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; checked: !!root.r.on; onToggled: { root.selectedByMouse(); if (root.r.toggle) root.r.toggle() } }
        Chip {
            visible: root.r.trail === "chip"; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            label: root.r.value || ""
            tint: root.r.tone === "ok" ? Theme.ok : root.r.tone === "warn" ? Theme.warn : root.r.tone === "danger" ? Theme.danger : Theme.accent
            MouseArea { anchors.fill: parent; enabled: root.hasDetails && !!root.r.activate; cursorShape: Qt.PointingHandCursor; onClicked: root.trailClicked() }
        }
        Rectangle {
            visible: root.r.trail === "button"; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            width: Math.max(Theme.s(96), buttonText.implicitWidth + Theme.s(28)); height: Theme.s(28); radius: Theme.s(8)
            color: root.r.busy ? Theme.surfaceAlt : (buttonHover.hovered ? Theme.accent : Theme.accentDim)
            Text { id: buttonText; anchors.centerIn: parent; text: root.r.value || ""; font.pixelSize: Theme.s(11); font.bold: true; color: Theme.text }
            HoverHandler { id: buttonHover }
            MouseArea { anchors.fill: parent; enabled: !root.r.busy; cursorShape: Qt.PointingHandCursor; onClicked: root.trailClicked() }
        }
        Row {
            visible: root.r.trail === "buttons"; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: Theme.s(2)
            Repeater { model: root.r.trail === "buttons" ? (root.r.buttons || []) : []
                IconButton { required property var modelData; icon: modelData.icon || ""; onClicked: { root.selectedByMouse(); if (root.r.button) root.r.button(modelData.action) } }
            }
        }
        Row {
            visible: root.r.trail === "choice"; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.s(2)
            IconButton { width: Theme.s(22); height: Theme.s(26); icon: "chevron-left"; onClicked: { root.selectedByMouse(); if (root.r.adjust) root.r.adjust(-1) } }
            Text {
                horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: parent.verticalCenter
                text: root.r.value || ""; font.pixelSize: Theme.s(11); color: Theme.text
            }
            IconButton { width: Theme.s(22); height: Theme.s(26); icon: "chevron-right"; onClicked: { root.selectedByMouse(); if (root.r.adjust) root.r.adjust(1) } }
        }
        Rectangle {
            visible: root.r.trail === "field"; anchors.fill: parent
            radius: Theme.s(8); color: Theme.bg
            border.width: 1; border.color: input.activeFocus ? Qt.alpha(Theme.accent, 0.6) : Qt.alpha(Theme.line, 0.8)
            TextInput {
                id: input
                anchors.left: parent.left; anchors.right: parent.right; anchors.leftMargin: Theme.s(10); anchors.rightMargin: Theme.s(10)
                anchors.verticalCenter: parent.verticalCenter
                clip: true; font.pixelSize: Theme.s(11); color: Theme.text; selectionColor: Theme.accentDim
                font.family: root.r.secret ? font.family : Theme.mono
                echoMode: root.r.secret ? TextInput.Password : TextInput.Normal
                inputMethodHints: root.r.numeric ? Qt.ImhDigitsOnly : Qt.ImhNone
                validator: root.r.numeric ? numericValidator : null
                Binding on text { when: !input.activeFocus; value: root.r.value !== undefined ? String(root.r.value) : "" }
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        if (root.r.commit) root.r.commit(input.text)
                        root.endEdit(); event.accepted = true
                    } else if (event.key === Qt.Key_Escape) {
                        root.endEdit(); event.accepted = true
                    }
                }
                Text {
                    visible: !input.text && !input.activeFocus
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.r.placeholder || ""; font: input.font; color: Theme.muted
                }
            }
            RegularExpressionValidator { id: numericValidator; regularExpression: /-?[0-9]*/ }
        }
        Item {
            visible: root.r.trail === "slider"; anchors.fill: parent
            IconButton {
                id: muteButton
                visible: root.r.muted !== undefined
                anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
                width: visible ? Theme.s(30) : 0
                icon: root.r.muteIcon || (root.r.muted ? "volume-x" : "volume-2")
                tint: root.r.muted ? Theme.warn : Theme.dim
                onClicked: { root.selectedByMouse(); if (root.r.toggleMute) root.r.toggleMute() }
            }
            Slider { opacity: root.r.muted ? 0.45 : 1; anchors.left: muteButton.right; anchors.leftMargin: muteButton.visible ? Theme.s(8) : 0; anchors.right: pct.left; anchors.rightMargin: Theme.s(10); anchors.verticalCenter: parent.verticalCenter; level: root.r.level || 0; onMoved: v => { root.selectedByMouse(); if (root.r.setLevel) root.r.setLevel(v) } }
            Text { id: pct; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; width: Theme.s(34); horizontalAlignment: Text.AlignRight; text: Math.round((root.r.level || 0) * 100) + "%"; font.family: Theme.mono; font.pixelSize: Theme.s(11); color: Theme.muted }
        }
    }
}
