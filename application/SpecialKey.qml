import QtQuick
import rawdogg

Rectangle {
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
    radius: Theme.keyRadius
    color: active ? Theme.nextCap : Theme.modCap
    border.color: active ? Theme.nextCapBorder : Theme.modCapBorder
    border.width: active ? 2 : 1

    Text {
        font.family: Theme.uiFamily
        anchors.centerIn: parent
        text: root.label
        color: root.active ? Theme.nextCapText : Theme.modCapText
        font.pixelSize: Math.round(root.unit * 0.22)
    }
}
