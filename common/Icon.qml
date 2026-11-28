import QtQuick

Image {
    property string name
    property color color: Theme.muted
    property real size: Theme.s(16)
    width: size; height: size
    sourceSize.width: Math.ceil(size); sourceSize.height: Math.ceil(size)
    opacity: color.a
    source: Icons.source(name, color)
}
