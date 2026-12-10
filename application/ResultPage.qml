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

    component Metric: Column {
        id: m
        property string label
        property string value
        property string unit: ""
        property bool accent: false
        property int size: 22
        spacing: 2

        Text {
            text: m.label
            color: Theme.onSurfaceVariantColor
            opacity: 0.7
            font.pixelSize: Theme.ui(11)
            font.weight: Font.Medium
            font.letterSpacing: 1.2
        }
        Row {
            spacing: Theme.sp1

            Text {
                id: num
                text: m.value
                color: m.accent ? Theme.primary : Theme.onSurfaceColor
                font.pixelSize: Theme.ui(m.size)
                font.weight: Font.Medium
            }
            Text {
                anchors.baseline: num.baseline
                visible: m.unit !== ""
                text: m.unit
                color: Theme.onSurfaceVariantColor
                font.pixelSize: Theme.ui(12)
            }
        }
    }

    ColumnLayout {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.sp5

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.sp3

            Text {
                text: root.r.phase || ""
                color: Theme.onSurfaceVariantColor
                font.pixelSize: Theme.ui(13)
            }
            Text {
                visible: root.r.newBest === true
                text: "★ personal best"
                color: Theme.primary
                font.pixelSize: Theme.ui(13)
            }
            Item {
                Layout.fillWidth: true
            }
            Text {
                text: root.r.passed ? "PASSED" : "FAILED"
                color: root.r.passed ? Theme.primary : Theme.error
                font.pixelSize: Theme.ui(14)
                font.bold: true
                font.letterSpacing: 1.2
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.sp8

            Metric {
                label: "WPM"
                value: String(Math.round(root.r.wpm || 0))
                size: 40
                accent: true
            }
            Metric {
                label: "ACCURACY"
                value: String(Math.round(root.r.acc || 0))
                unit: "%"
                size: 40
                accent: true
            }
            Item {
                Layout.fillWidth: true
            }
            Metric {
                Layout.alignment: Qt.AlignBottom
                label: "TIME"
                value: (root.r.secs || 0).toFixed(1)
                unit: "s"
            }
            Metric {
                Layout.alignment: Qt.AlignBottom
                label: "ERRORS"
                value: String(root.r.errors || 0)
            }
            Metric {
                Layout.alignment: Qt.AlignBottom
                label: "CHARS"
                value: String(root.r.chars || 0)
            }
        }

        Canvas {
            id: graph
            Layout.fillWidth: true
            Layout.preferredHeight: 150
            readonly property var w: root.r.wpmSeries || []
            readonly property var e: root.r.errSeries || []
            onWChanged: requestPaint()
            onEChanged: requestPaint()
            onWidthChanged: requestPaint()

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

        Flow {
            Layout.fillWidth: true
            spacing: Theme.sp8

            Repeater {
                model: root.r.keys || []

                delegate: Row {
                    id: kr
                    required property var modelData
                    readonly property bool accOk: modelData.tries > 0 && modelData.acc >= root.minAcc
                    readonly property bool spdOk: modelData.wpm > 0 && modelData.wpm >= root.engine.targetWpm
                    readonly property bool trOk: modelData.tries >= root.minTries
                    spacing: Theme.sp3

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: kr.modelData.label
                        color: Theme.onSurfaceColor
                        font.pixelSize: Theme.ui(22)
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter

                        Text {
                            text: (kr.modelData.acc * 100).toFixed(1) + "% / " + Math.round(root.minAcc * 100) + "%"
                            color: kr.accOk ? Theme.primary : Theme.error
                            font.pixelSize: Theme.ui(12)
                        }
                        Text {
                            text: Math.round(kr.modelData.wpm) + " / " + Math.round(root.engine.targetWpm) + " wpm"
                            color: kr.spdOk ? Theme.primary : Theme.error
                            font.pixelSize: Theme.ui(12)
                        }
                        Text {
                            text: Math.min(kr.modelData.tries, root.minTries) + " / " + root.minTries + " tries"
                            color: kr.trOk ? Theme.primary : Theme.error
                            font.pixelSize: Theme.ui(12)
                        }
                    }
                }
            }
        }

        Text {
            id: btn
            Layout.alignment: Qt.AlignHCenter
            text: "↻"
            color: btnArea.containsMouse ? Theme.primary : Theme.onSurfaceVariantColor
            font.pixelSize: Theme.ui(32)

            Behavior on color {
                ColorAnimation {
                    duration: Theme.durFast
                }
            }

            MouseArea {
                id: btnArea
                anchors.fill: parent
                anchors.margins: -Theme.sp2
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.next()
            }
        }
    }
}
