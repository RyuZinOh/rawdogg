pragma ComponentBehavior: Bound
import QtQuick
import rawdogg

Rectangle {
    id: root
    required property TypingController engine
    property real unit: 40
    property var pressed: ({})
    property real homeX: 0
    property real homeY: 0
    property real offX: 0
    property real offY: 0
    readonly property real pad: Theme.sp4
    readonly property var rowOffset: [0, 1.5, 1.75, 2.25]
    readonly property var specials: [
        {
            gx: 13,
            gy: 0,
            gw: 2,
            label: "Backspace",
            code: 14
        },
        {
            gx: 0,
            gy: 1,
            gw: 1.5,
            label: "Tab",
            code: 15
        },
        {
            gx: 0,
            gy: 2,
            gw: 1.75,
            label: "Caps",
            code: 58
        },
        {
            gx: 12.75,
            gy: 2,
            gw: 2.25,
            label: "Enter",
            code: 28
        },
        {
            gx: 0,
            gy: 3,
            gw: 2.25,
            label: "Shift",
            code: 42,
            shift: true
        },
        {
            gx: 12.25,
            gy: 3,
            gw: 2.75,
            label: "Shift",
            code: 54,
            shift: true
        },
        {
            gx: 0,
            gy: 4,
            gw: 1.25,
            label: "Ctrl",
            code: 29
        },
        {
            gx: 1.25,
            gy: 4,
            gw: 1.25,
            label: "Super",
            code: 125
        },
        {
            gx: 2.5,
            gy: 4,
            gw: 1.25,
            label: "Alt",
            code: 56
        },
        {
            gx: 3.75,
            gy: 4,
            gw: 6.25,
            label: "Space",
            code: 57
        },
        {
            gx: 10,
            gy: 4,
            gw: 1.25,
            label: "AltGr",
            code: 100
        },
        {
            gx: 11.25,
            gy: 4,
            gw: 1.25,
            label: "Super",
            code: 126
        },
        {
            gx: 12.5,
            gy: 4,
            gw: 1.25,
            label: "Menu",
            code: 127
        },
        {
            gx: 13.75,
            gy: 4,
            gw: 1.25,
            label: "Ctrl",
            code: 97
        }
    ]

    signal moved(real dx, real dy)

    implicitWidth: 15 * unit - 4 + pad * 2
    implicitHeight: 5 * unit - 4 + pad * 2
    x: homeX + offX
    y: homeY + offY
    radius: Theme.radiusLg
    color: Theme.surfaceContainerLowest
    border.width: 1
    border.color: Theme.outlineVariant

    function reset() {
        offX = 0;
        offY = 0;
        moved(0, 0);
    }

    DragHandler {
        id: drag
        target: null
        cursorShape: active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        property real startX: 0
        property real startY: 0

        onActiveChanged: {
            if (active) {
                startX = root.offX;
                startY = root.offY;
            } else {
                root.moved(root.offX, root.offY);
            }
        }
        onTranslationChanged: {
            const p = root.parent;
            root.offX = Math.max(-root.homeX, Math.min(startX + translation.x, p.width - root.width - root.homeX));
            root.offY = Math.max(-root.homeY, Math.min(startY + translation.y, p.height - root.height - root.homeY));
        }
    }

    TapHandler {
        acceptedButtons: Qt.LeftButton
        onDoubleTapped: root.reset()
    }

    Item {
        x: root.pad
        y: root.pad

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
                readonly property bool longBase: base.length > 1 && base.charCodeAt(0) < 0x900
                readonly property bool longShifted: shifted.length > 1 && shifted.charCodeAt(0) < 0x900
                readonly property real missRate: hits + misses >= 5 ? misses / (hits + misses) : 0
                readonly property color errTint: Qt.rgba(Theme.errorContainer.r, Theme.errorContainer.g, Theme.errorContainer.b, Math.min(0.9, missRate * 1.5))
                readonly property color fill: isDown ? (bad ? Theme.errorContainer : Theme.primary) : isNext ? (bad ? Theme.errorContainer : Theme.primaryContainer) : Qt.tint(Theme.level2, errTint)
                readonly property color fg: bad ? Theme.onErrorContainerColor : (isDown ? Theme.onPrimaryColor : Theme.onPrimaryContainerColor)
                property real pressScale: isDown ? 0.9 : 1
                property real flash: 0

                x: (root.rowOffset[row] + col) * root.unit
                y: row * root.unit
                width: (name === "BKSL" ? 1.5 : 1) * root.unit - 4
                height: root.unit - 4
                radius: Theme.keyRadius
                scale: pressScale
                color: fill

                onIsDownChanged: if (isDown)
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
                    font.pixelSize: Math.round(root.unit * (cap.longShifted ? 0.16 : 0.3))
                }

                Text {
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: 5
                    text: cap.base
                    color: cap.lit ? cap.fg : Theme.onSurfaceColor
                    opacity: cap.isNext && !cap.isDown && root.engine.nextShift ? 0.55 : 1
                    font.bold: cap.isNext && !root.engine.nextShift
                    font.pixelSize: Math.round(root.unit * (cap.longBase ? 0.2 : 0.3))
                }
            }
        }

        Repeater {
            model: root.specials

            delegate: SpecialKey {
                required property var modelData
                unit: root.unit
                gx: modelData.gx
                gy: modelData.gy
                gw: modelData.gw
                label: modelData.label
                down: !!root.pressed[modelData.code]
                active: modelData.shift === true ? root.engine.nextShift : modelData.code === root.engine.nextKey
            }
        }
    }
}
