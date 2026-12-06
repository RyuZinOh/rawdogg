import QtQuick
import rawdogg

Column {
    id: root
    property string label
    property string value
    property string sub: ""
    property color tint: Theme.onSurfaceColor

    spacing: 0

    Text {
        text: root.label.toUpperCase()
        color: Theme.onSurfaceVariantColor
        opacity: 0.7
        font.family: Theme.uiFamily
        font.pixelSize: 10 * Theme.uiScale
        font.letterSpacing: 1.6
    }

    Row {
        spacing: 6
        Text {
            id: main
            text: root.value
            color: root.tint
            font.family: Theme.uiFamily
            font.pixelSize: 22 * Theme.uiScale
            font.weight: Font.Medium
        }
        Text {
            visible: root.sub !== ""
            anchors.baseline: main.baseline
            text: root.sub
            color: root.tint
            opacity: 0.75
            font.family: Theme.uiFamily
            font.pixelSize: 12 * Theme.uiScale
        }
    }
}
