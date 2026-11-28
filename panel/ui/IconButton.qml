import QtQuick
import "../../common"
Rectangle {
    id: root
    property string icon
    property color tint: Theme.dim
    signal clicked()
    width: Theme.s(30); height: Theme.s(30); radius: Theme.s(8)
    color: hover.hovered ? Theme.surfaceAlt : "transparent"
    Icon { anchors.centerIn: parent; name: root.icon; color: root.tint; size: Theme.s(15) }
    HoverHandler { id: hover }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }
}
