pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import rawdogg

Item {
    id: root

    property real progress: 0
    readonly property real skew: height * 0.28
    readonly property real span: width + skew * 2
    readonly property bool running: anim.running

    signal covered

    function play() {
        anim.restart();
    }

    visible: running

    component Slab: Shape {
        id: slab
        property color fill
        width: root.span
        height: root.height
        x: root.progress <= 1 ? -root.span + root.progress * (root.span - root.skew) : -root.skew + (root.progress - 1) * (root.width + root.skew)

        ShapePath {
            strokeWidth: -1
            fillColor: slab.fill
            PathPolyline {
                path: [Qt.point(root.skew, 0), Qt.point(root.span, 0), Qt.point(root.span - root.skew, root.height), Qt.point(0, root.height), Qt.point(root.skew, 0)]
            }
        }
    }

    Slab {
        fill: Theme.primary
        transform: Translate {
            x: 60
        }
    }
    Slab {
        fill: Theme.level1
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
    }

    SequentialAnimation {
        id: anim
        NumberAnimation {
            target: root
            property: "progress"
            from: 0
            to: 1
            duration: 240
            easing.type: Easing.InCubic
        }
        ScriptAction {
            script: root.covered()
        }
        NumberAnimation {
            target: root
            property: "progress"
            to: 2
            duration: 280
            easing.type: Easing.OutCubic
        }
    }
}
