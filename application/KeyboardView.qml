pragma ComponentBehavior: Bound
import QtQuick
import rawdogg

Item {
    id: root
    required property TypingController engine
    property real unit: 40

    readonly property var rowOffset: [0, 1.5, 1.75, 2.25]

    implicitWidth: 15 * unit
    implicitHeight: 5 * unit

    Repeater {
        model: root.engine.keys

        delegate: Rectangle {
            id: cap
            required property string name
            required property int row
            required property int col
            required property int evdev
            required property string base
            required property string shifted
            required property int hits
            required property int misses
            readonly property bool isNext: evdev === root.engine.nextKey
            readonly property real missRate: hits + misses >= 5 ? misses / (hits + misses) : 0
            readonly property bool wordBase: base.length > 1 && base.charCodeAt(0) < 0x900
            readonly property bool wordShifted: shifted.length > 1 && shifted.charCodeAt(0) < 0x900

            x: (root.rowOffset[row] + col) * root.unit
            y: row * root.unit
            width: (name === "BKSL" ? 1.5 : 1) * root.unit - 4
            height: root.unit - 4
            radius: Theme.keyRadius
            color: isNext ? (root.engine.missed ? Theme.missCap : Theme.nextCap) : Qt.tint(Theme.cap, Qt.rgba(0.8, 0.35, 0.35, Math.min(0.4, missRate * 1.2)))
            border.color: isNext ? (root.engine.missed ? Theme.missCapBorder : Theme.nextCapBorder) : Theme.capBorder
            border.width: isNext ? 2 : 1
            Behavior on color {
                ColorAnimation {
                    duration: 90
                }
            }

            Text {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.margins: 5
                text: cap.shifted
                color: root.engine.nextShift && cap.isNext ? Theme.nextCapText : Theme.capShiftText
                font.pixelSize: Math.round(root.unit * (cap.wordShifted ? 0.16 : 0.3))
                font.family: Theme.fontFamily
            }
            Text {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 5
                text: cap.base
                color: cap.isNext && !root.engine.nextShift ? Theme.nextCapText : Theme.capText
                font.pixelSize: Math.round(root.unit * (cap.wordShifted ? 0.2 : 0.3))
                font.family: Theme.fontFamily
            }
        }
    }

    SpecialKey {
        unit: root.unit
        gx: 13
        gy: 0
        gw: 2
        label: "Backspace"
    }
    SpecialKey {
        unit: root.unit
        gx: 0
        gy: 1
        gw: 1.5
        label: "Tab"
    }
    SpecialKey {
        unit: root.unit
        gx: 0
        gy: 2
        gw: 1.75
        label: "Caps"
    }
    SpecialKey {
        unit: root.unit
        gx: 12.75
        gy: 2
        gw: 2.25
        label: "Enter"
    }
    SpecialKey {
        unit: root.unit
        gx: 0
        gy: 3
        gw: 2.25
        label: "Shift"
        active: root.engine.nextShift
    }
    SpecialKey {
        unit: root.unit
        gx: 12.25
        gy: 3
        gw: 2.75
        label: "Shift"
        active: root.engine.nextShift
    }
    SpecialKey {
        unit: root.unit
        gx: 0
        gy: 4
        gw: 1.25
        label: "Ctrl"
    }
    SpecialKey {
        unit: root.unit
        gx: 1.25
        gy: 4
        gw: 1.25
        label: "Super"
    }
    SpecialKey {
        unit: root.unit
        gx: 2.5
        gy: 4
        gw: 1.25
        label: "Alt"
    }
    SpecialKey {
        unit: root.unit
        gx: 3.75
        gy: 4
        gw: 6.25
        label: "Space"
        active: root.engine.nextKey === 57
    }
    SpecialKey {
        unit: root.unit
        gx: 10
        gy: 4
        gw: 1.25
        label: "AltGr"
    }
    SpecialKey {
        unit: root.unit
        gx: 11.25
        gy: 4
        gw: 1.25
        label: "Super"
    }
    SpecialKey {
        unit: root.unit
        gx: 12.5
        gy: 4
        gw: 1.25
        label: "Menu"
    }
    SpecialKey {
        unit: root.unit
        gx: 13.75
        gy: 4
        gw: 1.25
        label: "Ctrl"
    }
}
