import QtQuick
import rawdogg

Column {
    id: root
    property string title
    property string unit
    property real value
    signal step(int dir)
    width: parent ? parent.width : 0
    spacing: Theme.sp2

    Text {
        text: root.title
        color: Theme.onSurfaceVariantColor
        opacity: 0.7
        font.pixelSize: Theme.ui(12)
        font.weight: Font.Medium
        font.letterSpacing: 1.2
    }

    Item {
        width: root.width
        height: 40

        StepButton {
            glyph: "−"
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            onClicked: root.step(-1)
        }

        Row {
            anchors.centerIn: parent
            spacing: Theme.sp1

            Text {
                id: big
                text: Math.round(root.value)
                color: Theme.onSurfaceColor
                font.pixelSize: Theme.ui(26)
                font.weight: Font.Medium
            }
            Text {
                anchors.baseline: big.baseline
                text: root.unit
                color: Theme.onSurfaceVariantColor
                font.pixelSize: Theme.ui(14)
            }
        }

        StepButton {
            glyph: "+"
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            onClicked: root.step(1)
        }
    }
}
