pragma ComponentBehavior: Bound
import QtQuick
import rawdogg

Window {
    id: win
    width: 960
    height: 640
    visible: true
    color: Theme.background
    title: "rawdogg"

    readonly property real u: Math.max(36, Math.min(Theme.maxKeySize, width / 15.5, (height - 280) / 5))

    function esc(s) {
        return s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
    }

    function renderTarget(clusters, idx, states, pending, done, error) {
        let out = "";
        for (let i = 0; i < clusters.length; ++i) {
            const col = states[i] === 2 ? error : states[i] === 1 ? done : pending;
            let t = "<font color='" + col + "'>" + esc(clusters[i]) + "</font>";
            if (i === idx)
                t = "<u>" + t + "</u>";
            out += t;
        }
        return out;
    }
    TypingController {
        id: engine
        target: "सा सु से सो"
        Component.onCompleted: {
            setLayout("np");
            loadPhases("../data/np.toml");
        }
        onLayoutError: m => console.log("layout error:", m)
        onPhasesError: m => console.log("phases error:", m)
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
        radius: Theme.keyRadius
        color: active ? Theme.nextCap : Theme.modCap
        border.color: active ? Theme.nextCapBorder : Theme.modCapBorder
        border.width: active ? 2 : 1
        Text {
            anchors.centerIn: parent
            text: parent.label
            color: parent.active ? Theme.nextCapText : Theme.modCapText
            font.pixelSize: Math.round(win.u * 0.22)
        }
    }

    Column {
        anchors.centerIn: parent
        spacing: 16

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: engine.training
            text: engine.phaseLabel
            color: Theme.statusText
            font.pixelSize: 16
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            textFormat: Text.StyledText
            text: win.renderTarget(engine.clusters, engine.clusterIndex, engine.clusterStates, Theme.targetText, Theme.typedText, Theme.errorText)
            font.pixelSize: Math.min(56, win.height / 10)
            font.family: Theme.fontFamily
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            color: engine.typable ? Theme.statusText : Theme.errorText
            font.pixelSize: 16
            text: !engine.typable ? "not typable on this layout: " + engine.unreachable : engine.finished ? "done, errors: " + engine.errors : "errors: " + engine.errors
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Math.round(engine.wpm) + " wpm"
            color: Theme.typedText
            font.pixelSize: 28
            font.family: Theme.fontFamily
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: engine.training
            horizontalAlignment: Text.AlignHCenter
            text: engine.gateSummary
            color: Theme.statusText
            font.pixelSize: 16
            font.family: Theme.fontFamily
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 12
            visible: engine.training
            Text {
                text: "−"
                color: Theme.statusText
                font.pixelSize: 20
                MouseArea {
                    anchors.fill: parent
                    onClicked: engine.targetWpm -= 5
                }
            }
            Text {
                text: "target " + Math.round(engine.targetWpm) + " wpm"
                color: Theme.statusText
                font.pixelSize: 16
            }
            Text {
                text: "+"
                color: Theme.statusText
                font.pixelSize: 20
                MouseArea {
                    anchors.fill: parent
                    onClicked: engine.targetWpm += 5
                }
            }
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
                    readonly property bool isFocus: engine.training && (evdev === engine.focusKey1 || evdev === engine.focusKey2)

                    x: (board.rowOffset[row] + col) * win.u
                    y: row * win.u
                    width: win.u - 4
                    height: win.u - 4
                    radius: Theme.keyRadius
                    color: isNext ? Theme.nextCap : misses > 0 ? Theme.missCap : Theme.cap
                    border.color: isNext ? Theme.nextCapBorder : isFocus ? Theme.capText : misses > 0 ? Theme.missCapBorder : Theme.capBorder
                    border.width: isNext || isFocus ? 2 : 1

                    Text {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.margins: 5
                        text: cap.shifted
                        color: engine.nextShift && cap.isNext ? Theme.nextCapText : Theme.capShiftText
                        font.pixelSize: Math.round(win.u * 0.3)
                        font.family: Theme.fontFamily
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.margins: 5
                        text: cap.base
                        color: cap.isNext && !engine.nextShift ? Theme.nextCapText : Theme.capText
                        font.pixelSize: Math.round(win.u * 0.42)
                        font.family: Theme.fontFamily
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
