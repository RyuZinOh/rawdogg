import QtQuick
import rawdogg

Column {
    id: root

    property string label
    property string value
    property string sub: ""
    property bool big: false
    property color tint: Theme.onSurfaceColor
    property color subTint: tint

    spacing: 0

    Txt {
        role: "overline"
        text: root.label.toUpperCase()
        color: Theme.onSurfaceVariantColor
        opacity: 0.7
    }

    Row {
        spacing: Theme.sp1

        Txt {
            id: main
            role: root.big ? "headline" : "title"
            text: root.value
            color: root.tint
            font.pixelSize: root.big ? Theme.ui(34) : Theme.ui(16)
        }

        Txt {
            role: "caption"
            visible: root.sub !== ""
            anchors.baseline: main.baseline
            text: root.sub
            color: root.subTint
            opacity: 0.75
        }
    }
}
