import QtQuick
import QtQuick.Shapes
import rawdogg

Item {
    id: root

    property int shape: 0
    property bool lunar: false

    onShapeChanged: lunar = !lunar

    EmblemMorph {
        id: morph
        side: Math.min(root.width, root.height)
        mix: root.lunar ? 1 : 0

        Behavior on mix {
            NumberAnimation {
                duration: 600
                easing.type: Easing.InOutBack
            }
        }
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: -1
            fillColor: Theme.onPrimaryColor
            PathPolyline {
                path: morph.outline
            }
        }
    }
}
