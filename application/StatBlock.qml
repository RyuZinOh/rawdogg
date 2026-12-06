import QtQuick
import rawdogg

Column {
    id: root
    property string label
    property string value
    property string sub: ""
    property color tint: Theme.currentText

    spacing: 2

    Text {
        font.family: Theme.uiFamily
        text: root.label.toUpperCase()
        color: Theme.statusText
        font.pixelSize: 11 * Theme.uiScale
        font.letterSpacing: 1.5
    }

    Row {
        spacing: 8
        Text {
            font.family: Theme.uiFamily
            id: main
            text: root.value
            color: root.tint
            font.pixelSize: 26 * Theme.uiScale
            font.weight: Font.DemiBold
        }
        Text {
            font.family: Theme.uiFamily
            visible: root.sub !== ""
            anchors.baseline: main.baseline
            text: root.sub
            color: root.tint
            font.pixelSize: 12 * Theme.uiScale
        }
    }
}
