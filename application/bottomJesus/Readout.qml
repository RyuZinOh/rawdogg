import QtQuick
import rawdogg

Row {
    id: root
    property string value
    property string unit
    property bool lit: false
    spacing: 3

    Text {
        id: num
        text: root.value
        color: root.lit ? Theme.primary : Theme.onSurfaceColor
        font.pixelSize: Theme.ui(16)
        font.weight: Font.Medium

        Behavior on color {
            ColorAnimation {
                duration: Theme.durMed
            }
        }
    }
    Text {
        anchors.baseline: num.baseline
        text: root.unit
        color: Theme.onSurfaceVariantColor
        font.pixelSize: Theme.ui(12)
    }
}
