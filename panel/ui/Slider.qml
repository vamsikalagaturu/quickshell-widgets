import QtQuick
import "../../common"
Item {
    id: root
    property real level: 0
    signal moved(real level)
    height: Theme.s(16)
    function setAt(x) { moved(Math.max(0, Math.min(1, x / width))) }
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: Theme.s(6); radius: height / 2; color: Theme.line
        Rectangle { width: parent.width * Math.max(0, Math.min(1, root.level)); height: parent.height; radius: parent.radius; color: Theme.accent }
    }
    Rectangle { x: parent.width * Math.max(0, Math.min(1, root.level)) - width / 2; anchors.verticalCenter: parent.verticalCenter; width: Theme.s(14); height: width; radius: width / 2; color: Theme.text }
    MouseArea {
        anchors.fill: parent
        onPressed: mouse => root.setAt(mouse.x)
        onPositionChanged: mouse => { if (pressed) root.setAt(mouse.x) }
        onWheel: wheel => { root.moved(Math.max(0, Math.min(1, root.level + (wheel.angleDelta.y > 0 ? 0.05 : -0.05)))); wheel.accepted = true }
    }
}
