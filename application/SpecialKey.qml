import QtQuick
import rawdogg

KeyFace {
    id: root

    property real unit: 40
    property real gx: 0
    property real gy: 0
    property real gw: 1
    property bool active: false
    property string label: ""

    x: gx * unit
    y: gy * unit
    width: gw * unit - 4
    height: unit - 4
    target: active
    fill: down || active ? Theme.primary : Theme.level1

    Text {
        anchors.centerIn: parent
        text: root.label.toUpperCase()
        color: root.down || root.active ? Theme.onPrimaryColor : Theme.onSurfaceVariantColor
        font.weight: Font.Black
        font.italic: true
        font.pixelSize: Math.round(root.unit * 0.2)
    }
}
