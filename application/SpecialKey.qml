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

    property real pressScale: down ? 0.9 : 1
    property real flash: 0

    x: gx * unit
    y: gy * unit
    width: gw * unit - 4
    height: unit - 4
    radius: Theme.keyRadius
    scale: pressScale
    color: down ? Theme.primary : active ? Theme.primaryContainer : Theme.level1
    border.width: 0

    onDownChanged: if (down)
        flashAnim.restart()

    Behavior on color {
        ColorAnimation {
            duration: Theme.durFast
        }
    }

    Behavior on pressScale {
        SpringAnimation {
            spring: 4
            damping: 0.3
            epsilon: 0.001
        }
    }

    NumberAnimation {
        id: flashAnim
        target: root
        property: "flash"
        from: 1
        to: 0
        duration: 220
        easing.type: Easing.OutCubic
    }

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: Qt.alpha(Theme.onSurfaceColor, 0.35)
        opacity: root.flash
    }

    Text {
        anchors.centerIn: parent
        text: root.label
        color: root.down ? Theme.onPrimaryColor : root.active ? Theme.onPrimaryContainerColor : Theme.onSurfaceVariantColor
        font.weight: root.active ? Font.Bold : Font.Normal
        font.pixelSize: Math.round(root.unit * 0.22)
    }
}
