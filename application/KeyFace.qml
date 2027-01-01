pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import rawdogg

Item {
    id: face

    default property alias content: lid.data
    property color fill
    property color edge: Qt.darker(fill, 1.8)
    property bool down: false
    property bool target: false
    readonly property real depth: 5
    readonly property real cut: Math.round(height * 0.24)
    property real sink: down ? depth - 1 : 0

    z: down || target || burst.running ? 1 : 0

    onDownChanged: if (down)
        burst.restart()
    onTargetChanged: if (target)
        lock.restart()

    Behavior on sink {
        NumberAnimation {
            duration: 70
        }
    }

    component Plate: Shape {
        id: plate

        property color tint: "transparent"
        property color rim: "transparent"
        property real thickness: 1

        width: face.width
        height: face.height - face.depth
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: plate.thickness
            strokeColor: plate.rim
            fillColor: plate.tint
            PathPolyline {
                path: [Qt.point(face.cut, 0), Qt.point(plate.width, 0), Qt.point(plate.width, plate.height - face.cut), Qt.point(plate.width - face.cut, plate.height), Qt.point(0, plate.height), Qt.point(0, face.cut), Qt.point(face.cut, 0)]
            }
        }
    }

    Plate {
        y: face.depth
        tint: face.edge
    }

    Item {
        id: lid
        y: face.sink
        width: face.width
        height: face.height - face.depth

        Plate {
            z: -1
            tint: face.fill
            rim: face.target ? Theme.onSurfaceColor : Theme.outlineVariant

            Behavior on tint {
                ColorAnimation {
                    duration: Theme.durFast
                }
            }
        }
    }

    Plate {
        id: ring
        rim: Theme.primary
        thickness: 2
        opacity: 0
    }

    Plate {
        id: wave
        rim: Theme.primary
        thickness: 2
        opacity: 0
    }

    ParallelAnimation {
        id: lock
        NumberAnimation {
            target: ring
            property: "scale"
            from: 1.9
            to: 1.1
            duration: 260
            easing.type: Easing.OutBack
        }
        NumberAnimation {
            target: ring
            property: "opacity"
            from: 1
            to: 0
            duration: 420
            easing.type: Easing.InCubic
        }
    }

    ParallelAnimation {
        id: burst
        NumberAnimation {
            target: wave
            property: "scale"
            from: 1
            to: 1.8
            duration: 280
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: wave
            property: "opacity"
            from: 1
            to: 0
            duration: 280
        }
    }
}
