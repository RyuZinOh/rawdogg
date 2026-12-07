import QtQuick
import QtQuick.Shapes
import rawdogg

Item {
    id: root
    property var values: []
    property real goal: 0
    property color lineColor: Theme.primary
    readonly property int n: values.length
    readonly property bool hasGoal: goal > 0
    readonly property real padX: 2
    readonly property real padY: 3
    readonly property real labelW: hasGoal ? goalLabel.implicitWidth + 8 : 0
    readonly property real plotW: Math.max(1, width - labelW)
    readonly property real lo: n > 0 ? Math.min(Math.min.apply(null, values), hasGoal ? goal : Infinity) : 0
    readonly property real hi: n > 0 ? Math.max(Math.max.apply(null, values), goal) : 0
    readonly property real span: Math.max(1, hi - lo)
    readonly property real goalY: height - padY - (goal - lo) / span * (height - 2 * padY)
    readonly property var points: values.map((v, i) => Qt.point(n > 1 ? padX + i * (plotW - 2 * padX) / (n - 1) : plotW / 2, height - padY - (v - lo) / span * (height - 2 * padY)))
    Shape {
        anchors.fill: parent
        visible: root.n >= 2 && root.hasGoal
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: Theme.tertiary
            strokeWidth: 1
            strokeStyle: ShapePath.DashLine
            dashPattern: [3, 3]
            fillColor: "transparent"
            startX: 0
            startY: Math.round(root.goalY) + 0.5
            PathLine {
                x: root.plotW
                y: Math.round(root.goalY) + 0.5
            }
        }
    }
    Txt {
        id: goalLabel
        role: "micro"
        visible: root.n >= 2 && root.hasGoal
        text: Math.round(root.goal)
        color: Theme.tertiary
        x: root.plotW + 6
        y: Math.max(0, Math.min(root.height - height, root.goalY - height / 2))
    }
    Shape {
        anchors.fill: parent
        visible: root.points.length >= 2
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: root.lineColor
            strokeWidth: 2
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathPolyline {
                path: root.points
            }
        }
    }
}
