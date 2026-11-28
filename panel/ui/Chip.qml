import QtQuick
import "../../common"
Rectangle {
    property string label
    property color tint: Theme.accent
    height: Theme.s(22); width: caption.implicitWidth + Theme.s(16); radius: height / 2
    color: Qt.alpha(tint, 0.16)
    Text { id: caption; anchors.centerIn: parent; text: parent.label; font.pixelSize: Theme.s(10); font.bold: true; color: parent.tint }
}
