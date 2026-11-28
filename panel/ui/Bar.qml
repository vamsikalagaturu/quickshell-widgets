import QtQuick
import "../../common"
Rectangle {
    property real level: 0
    height: Theme.s(6); radius: height / 2; color: Theme.line
    Rectangle { width: parent.width * Math.max(0, Math.min(1, parent.level)); height: parent.height; radius: parent.radius; color: parent.level > 0.8 ? Theme.warn : Theme.accent }
}
