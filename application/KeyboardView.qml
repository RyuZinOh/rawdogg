pragma ComponentBehavior: Bound
import QtQuick
import rawdogg

Item {
    id: root
    required property TypingController engine
    property real unit: 40
    property var pressed: ({})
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
            readonly property bool isDown: !!root.pressed[evdev]
            readonly property bool bad: root.engine.missed
            readonly property bool lit: isDown || isNext
            readonly property bool homeMark: evdev === 33 || evdev === 36
            readonly property real missRate: hits + misses >= 5 ? misses / (hits + misses) : 0
            readonly property bool wordBase: base.length > 1 && base.charCodeAt(0) < 0x900
            readonly property bool wordShifted: shifted.length > 1 && shifted.charCodeAt(0) < 0x900
            readonly property color fg: isDown ? (bad ? Theme.onErrorContainerColor : Theme.onPrimaryColor) : (bad ? Theme.onErrorContainerColor : Theme.onPrimaryContainerColor)
            property real pressScale: isDown ? 0.9 : 1
            property real flash: 0
            x: (root.rowOffset[row] + col) * root.unit
            y: row * root.unit
            width: (name === "BKSL" ? 1.5 : 1) * root.unit - 4
            height: root.unit - 4
            radius: Theme.keyRadius
            scale: pressScale
            color: isDown ? (bad ? Theme.errorContainer : Theme.primary) : isNext ? (bad ? Theme.errorContainer : Theme.primaryContainer) : Qt.tint(Theme.level2, Qt.rgba(Theme.errorContainer.r, Theme.errorContainer.g, Theme.errorContainer.b, Math.min(0.9, missRate * 1.5)))
            border.width: 0
            onIsDownChanged: if (isDown)
                flashAnim.restart()
            Behavior on color {
                ColorAnimation {
                    duration: Theme.durFast
                }
            }
            Behavior on pressScale {
                Spring {
                    spring: 4
                    damping: 0.3
                }
            }
            NumberAnimation {
                id: flashAnim
                target: cap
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
                opacity: cap.flash
            }
            Rectangle {
                visible: cap.homeMark
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 3
                width: Math.round(root.unit * 0.25)
                height: 2
                radius: 1
                color: cap.lit ? cap.fg : Theme.onSurfaceVariantColor
                opacity: 0.6
            }
            Text {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.margins: 5
                text: cap.shifted
                color: cap.lit ? cap.fg : Theme.onSurfaceVariantColor
                opacity: cap.isNext && !cap.isDown && !root.engine.nextShift ? 0.55 : 1
                font.bold: cap.isNext && root.engine.nextShift
                font.pixelSize: Math.round(root.unit * (cap.wordShifted ? 0.16 : 0.3))
                font.family: Theme.fontFamily
            }
            Text {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 5
                text: cap.base
                color: cap.lit ? cap.fg : Theme.onSurfaceColor
                opacity: cap.isNext && !cap.isDown && root.engine.nextShift ? 0.55 : 1
                font.bold: cap.isNext && !root.engine.nextShift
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
        down: !!root.pressed[14]
    }
    SpecialKey {
        unit: root.unit
        gx: 0
        gy: 1
        gw: 1.5
        label: "Tab"
        down: !!root.pressed[15]
    }
    SpecialKey {
        unit: root.unit
        gx: 0
        gy: 2
        gw: 1.75
        label: "Caps"
        down: !!root.pressed[58]
    }
    SpecialKey {
        unit: root.unit
        gx: 12.75
        gy: 2
        gw: 2.25
        label: "Enter"
        down: !!root.pressed[28]
    }
    SpecialKey {
        unit: root.unit
        gx: 0
        gy: 3
        gw: 2.25
        label: "Shift"
        active: root.engine.nextShift
        down: !!root.pressed[42]
    }
    SpecialKey {
        unit: root.unit
        gx: 12.25
        gy: 3
        gw: 2.75
        label: "Shift"
        active: root.engine.nextShift
        down: !!root.pressed[54]
    }
    SpecialKey {
        unit: root.unit
        gx: 0
        gy: 4
        gw: 1.25
        label: "Ctrl"
        down: !!root.pressed[29]
    }
    SpecialKey {
        unit: root.unit
        gx: 1.25
        gy: 4
        gw: 1.25
        label: "Super"
        down: !!root.pressed[125]
    }
    SpecialKey {
        unit: root.unit
        gx: 2.5
        gy: 4
        gw: 1.25
        label: "Alt"
        down: !!root.pressed[56]
    }
    SpecialKey {
        unit: root.unit
        gx: 3.75
        gy: 4
        gw: 6.25
        label: "Space"
        active: root.engine.nextKey === 57
        down: !!root.pressed[57]
    }
    SpecialKey {
        unit: root.unit
        gx: 10
        gy: 4
        gw: 1.25
        label: "AltGr"
        down: !!root.pressed[100]
    }
    SpecialKey {
        unit: root.unit
        gx: 11.25
        gy: 4
        gw: 1.25
        label: "Super"
        down: !!root.pressed[126]
    }
    SpecialKey {
        unit: root.unit
        gx: 12.5
        gy: 4
        gw: 1.25
        label: "Menu"
        down: !!root.pressed[127]
    }
    SpecialKey {
        unit: root.unit
        gx: 13.75
        gy: 4
        gw: 1.25
        label: "Ctrl"
        down: !!root.pressed[97]
    }
}
