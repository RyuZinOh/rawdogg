pragma ComponentBehavior: Bound
import QtQuick
import rawdogg

Window {
    id: win
    width: 960
    height: 600
    visible: true
    color: "#111111"
    title: "rawdogg"

    readonly property real u: Math.max(36, Math.min(52, width / 15.5, (height - 220) / 5))

    TypingController {
        id: engine
        target: "सा सु से सो"
        Component.onCompleted: setLayout("np")
        onLayoutError: m => console.log("layout error:", m)
    }

    Item {
        anchors.fill: parent
        focus: true
        Keys.onPressed: e => {
            e.accepted = true;
            if (e.key === Qt.Key_Escape) {
                engine.restart();
                return;
            }
            if (e.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
                return;
            engine.keyPressed(e.nativeScanCode, (e.modifiers & Qt.ShiftModifier) !== 0);
        }
    }

    component Special: Rectangle {
        property real gx: 0
        property real gy: 0
        property real gw: 1
        property bool active: false
        property string label: ""
        x: gx * win.u
        y: gy * win.u
        width: gw * win.u - 4
        height: win.u - 4
        radius: 6
        color: active ? "#2a7a4a" : "#161616"
        border.color: active ? "#6c6" : "#2a2a2a"
        border.width: active ? 2 : 1
        Text {
            anchors.centerIn: parent
            text: parent.label
            color: parent.active ? "#fff" : "#777"
            font.pixelSize: Math.round(win.u * 0.22)
        }
    }

    Column {
        anchors.centerIn: parent
        spacing: 16

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: engine.target
            color: "#666"
            font.pixelSize: Math.min(48, win.height / 12)
            font.family: "Noto Sans Devanagari"
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: engine.typed
            color: "#6c6"
            font.pixelSize: Math.min(48, win.height / 12)
            font.family: "Noto Sans Devanagari"
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            color: engine.typable ? "#999" : "#c66"
            font.pixelSize: 18
            text: !engine.typable ? "not typable on this layout: " + engine.unreachable : engine.finished ? "done, errors: " + engine.errors : "next evdev: " + engine.nextKey + "  shift: " + engine.nextShift + "  errors: " + engine.errors
        }

        Item {
            id: board
            readonly property var rowOffset: [0, 1.5, 1.75, 2.25]
            width: 15 * win.u
            height: 5 * win.u
            anchors.horizontalCenter: parent.horizontalCenter

            Repeater {
                model: engine.keys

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

                    readonly property bool isNext: evdev === engine.nextKey

                    x: (board.rowOffset[row] + col) * win.u
                    y: row * win.u
                    width: win.u - 4
                    height: win.u - 4
                    radius: 6
                    color: isNext ? "#2a7a4a" : misses > 0 ? "#2a1717" : "#1c1c1c"
                    border.color: isNext ? "#6c6" : misses > 0 ? "#a44" : "#333"
                    border.width: isNext ? 2 : 1

                    Text {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.margins: 5
                        text: cap.shifted
                        color: engine.nextShift && cap.isNext ? "#fff" : "#999"
                        font.pixelSize: Math.round(win.u * 0.3)
                        font.family: "Noto Sans Devanagari"
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.margins: 5
                        text: cap.base
                        color: cap.isNext && !engine.nextShift ? "#fff" : "#ccc"
                        font.pixelSize: Math.round(win.u * 0.42)
                        font.family: "Noto Sans Devanagari"
                    }
                }
            }

            Special {
                gx: 13
                gy: 0
                gw: 2
                label: "Backspace"
            }

            Special {
                gx: 0
                gy: 1
                gw: 1.5
                label: "Tab"
            }
            Special {
                gx: 13.5
                gy: 1
                gw: 1.5
            }

            Special {
                gx: 0
                gy: 2
                gw: 1.75
                label: "Caps"
            }
            Special {
                gx: 13.75
                gy: 2
                gw: 1.25
                label: "Enter"
            }

            Special {
                gx: 0
                gy: 3
                gw: 1.25
                label: "Shift"
                active: engine.nextShift
            }
            Special {
                gx: 1.25
                gy: 3
                gw: 1
            }
            Special {
                gx: 12.25
                gy: 3
                gw: 2.75
                label: "Shift"
                active: engine.nextShift
            }

            Special {
                gx: 0
                gy: 4
                gw: 1.25
                label: "Ctrl"
            }
            Special {
                gx: 1.25
                gy: 4
                gw: 1.25
                label: "Super"
            }
            Special {
                gx: 2.5
                gy: 4
                gw: 1.25
                label: "Alt"
            }
            Special {
                gx: 3.75
                gy: 4
                gw: 6.25
                label: "Space"
                active: engine.nextKey === 57
            }
            Special {
                gx: 10
                gy: 4
                gw: 1.25
                label: "AltGr"
            }
            Special {
                gx: 11.25
                gy: 4
                gw: 1.25
                label: "Super"
            }
            Special {
                gx: 12.5
                gy: 4
                gw: 1.25
                label: "Menu"
            }
            Special {
                gx: 13.75
                gy: 4
                gw: 1.25
                label: "Ctrl"
            }
        }
    }
}
