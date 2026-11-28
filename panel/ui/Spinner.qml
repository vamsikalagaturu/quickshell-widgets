import QtQuick
import QtQuick.Shapes
import "../../common"
Item {
    id: spinner
    property bool running: true
    property color color: Theme.accent
    readonly property real stroke: Theme.s(2)
    visible: running
    width: Theme.s(14); height: width

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: Qt.alpha(spinner.color, 0.25); strokeWidth: spinner.stroke; fillColor: "transparent"
            PathAngleArc { centerX: spinner.width / 2; centerY: spinner.height / 2; radiusX: (spinner.width - spinner.stroke) / 2; radiusY: radiusX; startAngle: 0; sweepAngle: 360 }
        }
    }
    Shape {
        id: arc
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: spinner.color; strokeWidth: spinner.stroke; fillColor: "transparent"; capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: spinner.width / 2; centerY: spinner.height / 2; radiusX: (spinner.width - spinner.stroke) / 2; radiusY: radiusX; startAngle: -90; sweepAngle: 100 }
        }
        RotationAnimator on rotation { running: spinner.running && spinner.visible; from: 0; to: 360; duration: 800; loops: Animation.Infinite }
    }
}
