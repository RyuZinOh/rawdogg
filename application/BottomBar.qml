pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import rawdogg

Item {
    id: root

    property real radius: 15
    property color colour: Theme.surfaceContainer

    readonly property real length: width
    readonly property real thickness: height

    readonly property real notchPadding: 4
    readonly property real notchRadius: 18
    readonly property real notchRadiusBottom: 30
    readonly property real buttonSize: 40

    readonly property real topLine: radius
    readonly property real cc: thickness / 2 + radius / 2
    readonly property real fullFloorY: Math.min(thickness / 2 + radius / 2 + buttonSize / 2 + notchPadding, thickness)
    readonly property real fullDepth: Math.max(0, fullFloorY - topLine)

    property bool notchOpen: false
    property real notchProgress: notchOpen ? 1 : 0
    readonly property real depth: fullDepth * notchProgress

    readonly property string outlinePath: buildPath()

    function buildPath() {
        const R = radius;
        const W = length;
        const H = thickness;
        const T = topLine;

        const head = `M 0 ${H} L 0 0 Q 0 ${R} ${R} ${R}`;
        const tail = ` L ${W - R} ${R} Q ${W} ${R} ${W} 0 L ${W} ${H} Z`;

        let body = "";
        if (depth > 0.5) {
            const f = T + depth;
            const l = testButton.x - notchPadding;
            const r = testButton.x + testButton.width + notchPadding;
            const rt = Math.min(notchRadius, depth / 2);
            const rb = Math.min(notchRadiusBottom, (r - l) / 2, Math.max(0, depth - rt));
            body += ` L ${l - rt} ${T} Q ${l} ${T} ${l} ${T + rt}`;
            body += ` L ${l} ${f - rb} Q ${l} ${f} ${l + rb} ${f}`;
            body += ` L ${r - rb} ${f} Q ${r} ${f} ${r} ${f - rb}`;
            body += ` L ${r} ${T + rt} Q ${r} ${T} ${r + rt} ${T}`;
        }
        return head + body + tail;
    }

    Behavior on notchProgress {
        SpringAnimation {
            spring: 4
            damping: 0.25
            epsilon: 0.25
        }
    }

    HoverHandler {
        id: barHover
    }

    Timer {
        id: closeTimer
        interval: barHover.hovered ? 260 : 100
        onTriggered: root.notchOpen = false
    }

    Connections {
        target: testButton
        function onHoveredChanged() {
            if (testButton.hovered) {
                closeTimer.stop();
                root.notchOpen = true;
            } else {
                closeTimer.restart();
            }
        }
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            pathHints: ShapePath.PathSolid | ShapePath.PathNonIntersecting
            fillColor: root.colour
            strokeWidth: -1
            strokeColor: "transparent"

            PathSvg {
                path: root.outlinePath
            }
        }
    }

    Rectangle {
        id: testButton
        readonly property bool hovered: hover.hovered
        width: 72
        height: root.buttonSize
        radius: height / 2
        color: root.colour
        x: Math.round((root.length - width) / 2)
        y: Math.round(root.cc - height / 2)

        HoverHandler {
            id: hover
        }

        Text {
            anchors.centerIn: parent
            text: "Test"
            font.family: Theme.uiFamily
            font.pixelSize: Theme.ui(14)
            font.bold: true
            color: testButton.hovered ? Theme.primary : Theme.onSurfaceVariantColor

            Behavior on color {
                ColorAnimation {
                    duration: 150
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: console.log("test button clicked")
        }
    }
}
