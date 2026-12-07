import QtQuick
import rawdogg

Rectangle {
    id: root

    property real unit: 40
    property real gx: 0
    property real gy: 0
    property real gw: 1
    property bool active: false
    property bool down: false
    property string label: ""
    property real pressScale: down ? 0.94 : 1

    x: gx * unit
    y: gy * unit
    width: gw * unit - 4
    height: unit - 4
    radius: Theme.keyRadius
    scale: pressScale
    color: down ? Theme.primary : Theme.level1
    border.color: active || down ? Theme.primary : Theme.outlineVariant
    border.width: active || down ? 2 : 1

    Behavior on color {
        ColorAnimation {
            duration: Theme.durFast
        }
    }

    Behavior on pressScale {
        Spring {}
    }

    Txt {
        role: "micro"
        anchors.centerIn: parent
        text: root.label
        color: root.down ? Theme.onPrimaryColor : root.active ? Theme.primary : Theme.onSurfaceVariantColor
        font.weight: root.active ? Font.Bold : Font.Normal
        font.pixelSize: Math.round(root.unit * 0.22)
    }
}
