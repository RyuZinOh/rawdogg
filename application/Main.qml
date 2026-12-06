pragma ComponentBehavior: Bound
import QtQuick
import rawdogg

Window {
    id: win
    width: 1100
    height: 760
    minimumWidth: 800
    minimumHeight: 620
    visible: true
    color: Theme.background
    title: "rawdogg"

    readonly property real pad: 48
    readonly property real labelWidth: 90
    readonly property real u: Math.max(24, Math.min(56, (width - 2 * pad) / 15, (height - 420) / 5))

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
            loadPhases(":/qt/qml/rawdogg/data/np.toml", ":/qt/qml/rawdogg/data/words_np.toml");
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

    component RowLabel: Text {
        width: win.labelWidth
        color: Theme.statusText
        font.pixelSize: 15
    }

    component StepText: Text {
        signal clicked
        color: area.containsMouse ? Theme.currentText : Theme.capText
        font.pixelSize: 20
        MouseArea {
            id: area
            anchors.fill: parent
            anchors.margins: -6
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.clicked()
        }
    }

    Column {
        id: info
        anchors.top: parent.top
        anchors.topMargin: 32
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: win.pad
        anchors.rightMargin: win.pad
        spacing: 12

        Row {
            spacing: 0
            RowLabel {
                text: "Metrics"
            }
            Row {
                spacing: 32
                Text {
                    color: Theme.currentText
                    font.pixelSize: 16
                    text: "Speed  " + Math.round(engine.wpm) + " wpm"
                }
                Text {
                    font.pixelSize: 16
                    color: engine.wpmDelta >= 0 ? Theme.typedText : Theme.errorText
                    text: "Average  " + engine.avgWpm.toFixed(1) + " wpm  " + (engine.wpmDelta >= 0 ? "↑ +" : "↓ ") + engine.wpmDelta.toFixed(1)
                }
                Text {
                    font.pixelSize: 16
                    color: engine.accDelta >= 0 ? Theme.typedText : Theme.errorText
                    text: "Accuracy  " + engine.avgAcc.toFixed(1) + "%  " + (engine.accDelta >= 0 ? "↑ +" : "↓ ") + engine.accDelta.toFixed(2) + "%"
                }
                Text {
                    font.pixelSize: 16
                    color: engine.errors > 0 ? Theme.errorText : Theme.statusText
                    text: "Errors  " + engine.errors
                }
            }
        }

        Row {
            visible: engine.training
            spacing: 0
            RowLabel {
                text: "All keys"
            }
            Flow {
                width: info.width - win.labelWidth
                spacing: 3
                Repeater {
                    model: engine.strip
                    delegate: Rectangle {
                        id: chip
                        required property var modelData
                        readonly property real ratio: Math.min(1, modelData.wpm / Math.max(1, engine.targetWpm))
                        width: 30
                        height: 28
                        radius: 3
                        opacity: modelData.locked ? 0.35 : 1
                        color: modelData.locked ? Theme.modCap : modelData.tries === 0 ? Theme.cap : Qt.hsla(0.02 + ratio * 0.3, 0.45, 0.5, 1)
                        border.width: modelData.focus ? 2 : 0
                        border.color: Theme.currentText
                        Text {
                            anchors.centerIn: parent
                            text: chip.modelData.label
                            color: chip.modelData.tries === 0 || chip.modelData.locked ? Theme.modCapText : Theme.background
                            font.pixelSize: 16
                            font.family: Theme.fontFamily
                            font.underline: chip.modelData.passed
                        }
                    }
                }
            }
        }

        Row {
            visible: engine.training
            spacing: 0
            RowLabel {
                text: "Current"
            }
            Text {
                color: Theme.statusText
                font.pixelSize: 15
                font.family: Theme.fontFamily
                text: engine.gateSummary
            }
        }

        Row {
            visible: engine.training
            spacing: 0
            RowLabel {
                text: "Phase"
            }
            Text {
                color: Theme.capText
                font.pixelSize: 16
                text: engine.phaseLabel
            }
        }
        Row {
            visible: engine.training && engine.lastResult !== ""
            spacing: 0
            RowLabel {
                text: "Last"
            }
            Text {
                color: engine.lastPassed ? Theme.typedText : Theme.errorText
                font.pixelSize: 15
                font.family: Theme.fontFamily
                text: engine.lastPassed ? engine.lastResult : "not passed: " + engine.lastResult
            }
        }

        Row {
            visible: engine.training
            spacing: 0
            RowLabel {
                text: "Target"
            }
            Row {
                spacing: 14
                StepText {
                    text: "−"
                    onClicked: engine.targetWpm -= 5
                }
                Text {
                    color: Theme.capText
                    font.pixelSize: 16
                    text: Math.round(engine.targetWpm) + " wpm"
                }
                StepText {
                    text: "+"
                    onClicked: engine.targetWpm += 5
                }
            }
        }
        Row {
            spacing: 0
            RowLabel {
                text: "Daily goal"
            }
            StepText {
                text: "−"
                onClicked: engine.dailyGoal -= 5
            }
            Text {
                color: Theme.capText
                font.pixelSize: 16
                text: engine.dailyMinutes.toFixed(1) + " / " + Math.round(engine.dailyGoal) + " min"
            }
            StepText {
                text: "+"
                onClicked: engine.dailyGoal += 5
            }
            Row {
                spacing: 14
                Text {
                    color: Theme.capText
                    font.pixelSize: 16
                    text: engine.dailyMinutes.toFixed(1) + " / " + engine.dailyGoal + " min"
                }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 240
                    height: 8
                    radius: 4
                    color: Theme.cap
                    Rectangle {
                        width: parent.width * Math.min(1, engine.dailyMinutes / engine.dailyGoal)
                        height: parent.height
                        radius: 4
                        color: Theme.typedText
                    }
                }
            }
        }
    }

    Item {
        anchors.top: info.bottom
        anchors.bottom: board.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: win.pad
        anchors.rightMargin: win.pad

        Text {
            id: typing
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignLeft
            wrapMode: Text.WordWrap
            lineHeight: 0.85
            lineHeightMode: Text.ProportionalHeight
            textFormat: Text.StyledText
            text: win.renderTarget(engine.clusters, engine.clusterIndex, engine.clusterStates, Theme.targetText, Theme.typedText, Theme.errorText)
            font.pixelSize: Math.max(30, Math.min(52, win.height / 13))
            font.family: Theme.fontFamily
        }

        Text {
            anchors.top: typing.bottom
            anchors.topMargin: 12
            anchors.left: parent.left
            visible: !engine.typable
            color: Theme.errorText
            font.pixelSize: 16
            text: "not typable on this layout: " + engine.unreachable
        }
    }

    Item {
        id: board
        readonly property var rowOffset: [0, 1.5, 1.75, 2.25]
        width: 15 * win.u
        height: 5 * win.u
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 28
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
                radius: Theme.keyRadius
                color: isNext ? Theme.nextCap : Theme.cap
                border.color: isNext ? Theme.nextCapBorder : Theme.capBorder
                border.width: isNext ? 2 : 1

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
