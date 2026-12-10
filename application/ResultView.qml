pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import rawdogg

Item {
    id: root
    required property TypingController engine
    readonly property var r: engine.result
    readonly property int minTries: 15
    readonly property real minAcc: 0.90

    signal next

    component Big: Column {
        id: bg
        property string label
        property string value
        property string unit: ""
        Text {
            text: bg.label
            color: Theme.onSurfaceVariantColor
            opacity: 0.7
            font.pixelSize: Theme.ui(12)
            font.letterSpacing: 1.2
        }
        Row {
            spacing: Theme.sp1
            Text {
                id: bv
                text: bg.value
                color: Theme.primary
                font.pixelSize: Theme.ui(56)
                font.weight: Font.Medium
            }
            Text {
                anchors.baseline: bv.baseline
                text: bg.unit
                color: Theme.onSurfaceVariantColor
                font.pixelSize: Theme.ui(14)
            }
        }
    }

    component Small: Column {
        id: sm
        property string label
        property string value
        Text {
            text: sm.label
            color: Theme.onSurfaceVariantColor
            opacity: 0.7
            font.pixelSize: Theme.ui(12)
            font.letterSpacing: 1.2
        }
        Text {
            text: sm.value
            color: Theme.onSurfaceColor
            font.pixelSize: Theme.ui(24)
            font.weight: Font.Medium
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Theme.sp5

        Item {
            Layout.fillWidth: true
            implicitHeight: status.implicitHeight

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.r.phase || ""
                color: Theme.onSurfaceVariantColor
                font.pixelSize: Theme.ui(14)
            }
            Text {
                id: status
                anchors.right: parent.right
                text: root.r.passed ? "PASSED" : "FAILED"
                color: root.r.passed ? Theme.primary : Theme.error
                font.pixelSize: Theme.ui(16)
                font.bold: true
                font.letterSpacing: 1.2
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.sp10

            Big {
                label: "WPM"
                value: String(Math.round(root.r.wpm || 0))
            }
            Big {
                label: "ACCURACY"
                value: String(Math.round(root.r.acc || 0))
                unit: "%"
            }
            Item {
                Layout.fillWidth: true
            }
            Small {
                Layout.alignment: Qt.AlignBottom
                label: "TIME"
                value: (root.r.secs || 0).toFixed(1) + "s"
            }
            Small {
                Layout.alignment: Qt.AlignBottom
                label: "ERRORS"
                value: String(root.r.errors || 0)
            }
            Small {
                Layout.alignment: Qt.AlignBottom
                label: "CHARS"
                value: String(root.r.chars || 0)
            }
        }

        Text {
            visible: root.r.newBest === true
            text: "★ new personal best"
            color: Theme.primary
            font.pixelSize: Theme.ui(14)
        }

        Canvas {
            id: graph
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 100
            readonly property var w: root.r.wpmSeries || []
            readonly property var e: root.r.errSeries || []
            onWChanged: requestPaint()
            onEChanged: requestPaint()
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()

            Connections {
                target: Theme
                function onChanged() {
                    graph.requestPaint();
                }
            }

            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const n = w.length;
                if (n < 2)
                    return;
                let max = root.engine.targetWpm;
                for (const v of w)
                    max = Math.max(max, v);
                max *= 1.15;
                const px = i => i / (n - 1) * width;
                const py = v => height - 8 - v / max * (height - 16);

                ctx.globalAlpha = 0.5;
                ctx.strokeStyle = Theme.outline.toString();
                ctx.lineWidth = 1;
                ctx.setLineDash([4, 4]);
                ctx.beginPath();
                ctx.moveTo(0, py(root.engine.targetWpm));
                ctx.lineTo(width, py(root.engine.targetWpm));
                ctx.stroke();
                ctx.setLineDash([]);

                ctx.globalAlpha = 1;
                ctx.strokeStyle = Theme.primary.toString();
                ctx.lineWidth = 2.5;
                ctx.lineJoin = "round";
                ctx.beginPath();
                for (let i = 0; i < n; ++i) {
                    if (i === 0)
                        ctx.moveTo(px(i), py(w[i]));
                    else
                        ctx.lineTo(px(i), py(w[i]));
                }
                ctx.stroke();

                ctx.fillStyle = Theme.error.toString();
                for (let i = 0; i < n; ++i) {
                    if (e[i] > 0) {
                        ctx.beginPath();
                        ctx.arc(px(i), py(w[i]), 3 + Math.min(3, e[i]), 0, Math.PI * 2);
                        ctx.fill();
                    }
                }
            }
        }

        Column {
            Layout.fillWidth: true
            spacing: Theme.sp2

            Text {
                text: "FOCUS KEYS"
                color: Theme.onSurfaceVariantColor
                opacity: 0.7
                font.pixelSize: Theme.ui(12)
                font.letterSpacing: 1.2
            }

            Repeater {
                model: root.r.keys || []
                delegate: Row {
                    id: kr
                    required property var modelData
                    readonly property bool accOk: modelData.tries > 0 && modelData.acc >= root.minAcc
                    readonly property bool spdOk: modelData.wpm > 0 && modelData.wpm >= root.engine.targetWpm
                    readonly property bool trOk: modelData.tries >= root.minTries
                    spacing: Theme.sp6

                    Text {
                        width: 40
                        text: kr.modelData.label
                        color: Theme.onSurfaceColor
                        font.pixelSize: Theme.ui(20)
                    }
                    Text {
                        width: 150
                        text: (kr.modelData.acc * 100).toFixed(1) + "% / " + Math.round(root.minAcc * 100) + "%"
                        color: kr.accOk ? Theme.primary : Theme.error
                        font.pixelSize: Theme.ui(14)
                    }
                    Text {
                        width: 150
                        text: Math.round(kr.modelData.wpm) + " / " + Math.round(root.engine.targetWpm) + " wpm"
                        color: kr.spdOk ? Theme.primary : Theme.error
                        font.pixelSize: Theme.ui(14)
                    }
                    Text {
                        text: Math.min(kr.modelData.tries, root.minTries) + " / " + root.minTries + " tries"
                        color: kr.trOk ? Theme.primary : Theme.error
                        font.pixelSize: Theme.ui(14)
                    }
                }
            }
        }

        Rectangle {
            id: btn
            readonly property bool hovered: btnArea.containsMouse
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: btnRow.implicitWidth + Theme.sp8
            implicitHeight: 48
            radius: height / 2
            color: btnArea.pressed ? Theme.primary : Qt.tint(Theme.level4, Qt.rgba(Theme.onSurfaceColor.r, Theme.onSurfaceColor.g, Theme.onSurfaceColor.b, hovered ? Theme.stateHover : 0))

            Behavior on color {
                ColorAnimation {
                    duration: Theme.durFast
                }
            }

            Row {
                id: btnRow
                anchors.centerIn: parent
                spacing: Theme.sp2

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "↻"
                    color: btnArea.pressed ? Theme.onPrimaryColor : Theme.onSurfaceColor
                    font.pixelSize: Theme.ui(22)
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "next lesson"
                    color: btnArea.pressed ? Theme.onPrimaryColor : Theme.onSurfaceVariantColor
                    font.pixelSize: Theme.ui(14)
                }
            }

            MouseArea {
                id: btnArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.next()
            }
        }
    }
}
