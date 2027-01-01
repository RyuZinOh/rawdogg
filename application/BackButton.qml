pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import rawdogg

Item {
    id: root

    readonly property bool hovered: area.containsMouse
    property real pop: hovered ? 1 : 0

    signal clicked

    width: 190
    height: 58

    Behavior on pop {
        NumberAnimation {
            duration: Theme.durMed
            easing.type: Easing.OutBack
        }
    }

    Shape {
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: -1
            fillColor: Theme.primaryContainer
            PathPolyline {
                path: [Qt.point(-14 - root.pop * 10, 12), Qt.point(root.width + 4 + root.pop * 14, -8), Qt.point(root.width - 22 + root.pop * 8, root.height + 8), Qt.point(6 - root.pop * 6, root.height - 4), Qt.point(-14 - root.pop * 10, 12)]
            }
        }

        ShapePath {
            strokeWidth: -1
            fillColor: Theme.primary
            PathPolyline {
                path: [Qt.point(0, 4), Qt.point(root.width, 0), Qt.point(root.width - 30, root.height), Qt.point(14, root.height - 8), Qt.point(0, 4)]
            }
        }
    }

    Row {
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: -8 + root.pop * 6
        spacing: Theme.sp3
        rotation: -3

        Text {
            id: label
            text: "BACK"
            color: Theme.onPrimaryColor
            font.pixelSize: Theme.ui(22)
            font.weight: Font.Black
            font.italic: true
        }

        Text {
            anchors.baseline: label.baseline
            text: "esc"
            color: Theme.onPrimaryColor
            opacity: 0.6
            font.pixelSize: Theme.ui(11)
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
