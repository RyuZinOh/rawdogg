pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import rawdogg

Item {
    id: root

    required property TypingController engine
    property real unit: 40
    property var pressed: ({})
    property real homeX: 0
    property real homeY: 0
    property real offX: 0
    property real offY: 0
    property int combo: 0
    property int best: 0
    property int seen: 0
    property bool free: false
    readonly property real header: free ? 0 : 28
    readonly property real pad: Theme.sp4
    readonly property real notch: 28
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
    implicitHeight: 5 * unit - 4 + pad * 2 + header
    x: homeX + offX
    y: homeY + offY
    transform: Translate {
        id: jolt
    }

    function reset() {
        offX = 0;
        offY = 0;
        moved(0, 0);
    }

    Component.onCompleted: seen = engine.typed.length

    Connections {
        target: root.engine
        function onTypingChanged() {
            const n = root.engine.typed.length;
            if (n > root.seen) {
                if (root.engine.missed) {
                    root.combo = 0;
                    shake.restart();
                } else {
                    root.combo += 1;
                    root.best = Math.max(root.best, root.combo);
                    comboPop.restart();
                }
            }
            root.seen = n;
        }
    }

    SequentialAnimation {
        id: shake
        NumberAnimation {
            target: jolt
            property: "x"
            to: -9
            duration: 40
        }
        NumberAnimation {
            target: jolt
            property: "x"
            to: 7
            duration: 60
        }
        NumberAnimation {
            target: jolt
            property: "x"
            to: 0
            duration: 60
        }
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

    Shape {
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: -1
            fillColor: Theme.primaryContainer
            PathPolyline {
                path: [Qt.point(-10, 24), Qt.point(root.width + 8, -6), Qt.point(root.width - 6, root.height + 8), Qt.point(16, root.height + 2), Qt.point(-10, 24)]
            }
        }

        ShapePath {
            strokeWidth: 2
            strokeColor: Theme.primary
            fillColor: Theme.surfaceContainerLowest
            PathPolyline {
                path: [Qt.point(root.notch, 0), Qt.point(root.width, 0), Qt.point(root.width, root.height - root.notch), Qt.point(root.width - root.notch, root.height), Qt.point(0, root.height), Qt.point(0, root.notch), Qt.point(root.notch, 0)]
            }
        }
    }

    Text {
        x: root.notch + Theme.sp2
        y: Theme.sp2
        visible: !root.free
        text: "BEST  " + root.best
        color: Theme.onSurfaceVariantColor
        font.pixelSize: Theme.ui(11)
        font.weight: Font.Black
        font.italic: true
    }

    Text {
        id: comboText
        anchors.right: parent.right
        anchors.rightMargin: root.pad
        y: Theme.sp1
        visible: !root.free
        text: "COMBO ×" + root.combo
        color: root.combo >= 10 ? Theme.primary : Theme.onSurfaceVariantColor
        transformOrigin: Item.Right
        font.pixelSize: Theme.ui(18)
        font.weight: Font.Black
        font.italic: true

        NumberAnimation {
            id: comboPop
            target: comboText
            property: "scale"
            from: 1.35
            to: 1
            duration: Theme.durMed
            easing.type: Easing.OutBack
        }
    }

    Item {
        x: root.pad
        y: root.pad + root.header

        Repeater {
            model: root.engine.keys
            delegate: KeyFace {
                id: cap

                required property string name
                required property int row
                required property int col
                required property int evdev
                required property string base
                required property string shifted
                required property int hits
                required property int misses

                readonly property bool isNext: !root.free && evdev === root.engine.nextKey
                readonly property bool bad: !root.free && root.engine.missed
                readonly property real missRate: !root.free && hits + misses >= 5 ? misses / (hits + misses) : 0
                readonly property bool lit: down || isNext
                readonly property bool homeMark: evdev === 33 || evdev === 36
                readonly property bool longBase: base.length > 1 && base.charCodeAt(0) < 0x900
                readonly property bool longShifted: shifted.length > 1 && shifted.charCodeAt(0) < 0x900
                readonly property color errTint: Qt.rgba(Theme.errorContainer.r, Theme.errorContainer.g, Theme.errorContainer.b, Math.min(0.9, missRate * 1.5))
                readonly property color fg: bad ? Theme.onErrorContainerColor : Theme.onPrimaryColor

                x: (root.rowOffset[row] + col) * root.unit
                y: row * root.unit
                width: (name === "BKSL" ? 1.5 : 1) * root.unit - 4
                height: root.unit - 4
                down: !!root.pressed[evdev]
                target: isNext
                fill: lit ? (bad ? Theme.errorContainer : Theme.primary) : Qt.tint(Theme.level3, errTint)

                Rectangle {
                    visible: cap.homeMark
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 3
                    width: Math.round(root.unit * 0.25)
                    height: 2
                    color: cap.lit ? cap.fg : Theme.primary
                }

                Text {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.leftMargin: 7
                    anchors.topMargin: 2
                    text: cap.shifted
                    color: cap.lit ? cap.fg : Theme.onSurfaceVariantColor
                    opacity: cap.isNext && !cap.down && !root.engine.nextShift ? 0.55 : 1
                    font.bold: cap.isNext && root.engine.nextShift
                    font.pixelSize: Math.round(root.unit * (cap.longShifted ? 0.16 : 0.26))
                }

                Text {
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.rightMargin: 6
                    anchors.bottomMargin: 2
                    text: cap.base
                    color: cap.lit ? cap.fg : Theme.onSurfaceColor
                    opacity: cap.isNext && !cap.down && root.engine.nextShift ? 0.55 : 1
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
                active: !root.free && (modelData.shift === true ? root.engine.nextShift : modelData.code === root.engine.nextKey)
            }
        }
    }
}
