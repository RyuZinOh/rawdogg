import QtQuick
import QtQuick.Shapes
import rawdogg

Item {
    id: root
    property int shape: 0
    property int count: 5
    property int last: 0
    property int target: 0
    property real turn: target
    readonly property int step: Math.round(turn)
    readonly property real offset: turn - step
    readonly property real amount: Math.min(1, 2 * Math.abs(offset))
    readonly property real blob: amount * amount * (3 - 2 * amount)
    Component.onCompleted: last = shape
    onShapeChanged: {
        let d = shape - last;
        if (Math.abs(d) > count / 2)
            d = -d;
        last = shape;
        target = Math.round(turn) + Math.sign(d);
    }
    Behavior on turn {
        NumberAnimation {
            duration: 380
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.38, 1.21, 0.22, 1, 1, 1]
        }
    }
    EmblemMorph {
        id: morph
        side: Math.min(root.width, root.height)
        lunar: root.step % 2 !== 0
        blob: root.blob
    }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        scale: 1 - 0.15 * root.blob
        ShapePath {
            strokeWidth: -1
            fillColor: Theme.onPrimaryColor
            PathPolyline {
                path: morph.outline
            }
        }
    }
}
