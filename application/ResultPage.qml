pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import rawdogg

Item {
    id: root

    required property TypingController engine
    readonly property var r: engine.result
    readonly property bool passed: r.passed === true
    readonly property var series: r.wpmSeries || []
    readonly property var misses: r.errSeries || []
    readonly property real peak: Math.max(engine.targetWpm, ...series) * 1.1
    readonly property real dialSize: Math.max(240, Math.min(height - 130, width * 0.44))
    readonly property real inner: dialSize * 0.27
    readonly property real reach: dialSize / 2 - inner
    property real grow

    signal next

    NumberAnimation on grow {
        from: 0
        to: 1
        duration: 800
        easing.type: Easing.OutCubic
    }

    component Stat: Column {
        id: stat
        property string label
        property string value

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: stat.value
            color: Theme.onSurfaceColor
            font.pixelSize: Theme.ui(30)
            font.weight: Font.Black
            font.italic: true
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: stat.label
            color: Theme.onSurfaceVariantColor
            font.pixelSize: Theme.ui(11)
            font.letterSpacing: 2
        }
    }

    component Arc: ShapePath {
        id: arc
        property real radius
        property real sweep
        property color tint

        strokeWidth: 8
        strokeColor: tint
        fillColor: "transparent"
        capStyle: ShapePath.RoundCap

        PathAngleArc {
            centerX: 55
            centerY: 55
            radiusX: arc.radius
            radiusY: arc.radius
            startAngle: -90
            sweepAngle: arc.sweep
        }
    }

    Item {
        id: dial
        width: root.dialSize
        height: width
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.max(0, (root.height - 120 - height) / 2)

        Repeater {
            model: root.series
            delegate: Item {
                id: spoke
                required property real modelData
                required property int index

                x: dial.width / 2
                y: dial.height / 2
                rotation: index * 360 / root.series.length

                Rectangle {
                    width: Math.max(3, Math.min(14, 2 * Math.PI * root.inner / root.series.length - 3))
                    height: Math.max(4, root.reach * spoke.modelData / root.peak * root.grow)
                    x: -width / 2
                    y: -root.inner - height
                    radius: width / 2
                    color: root.misses[spoke.index] > 0 ? Theme.error : spoke.modelData >= root.engine.targetWpm ? Theme.primary : Theme.primaryContainer
                }
            }
        }

        Rectangle {
            anchors.centerIn: parent
            width: 2 * (root.inner + root.reach * root.engine.targetWpm / root.peak)
            height: width
            radius: width / 2
            color: "transparent"
            border.width: 1
            border.color: Qt.alpha(Theme.onSurfaceColor, 0.4)
        }

        Column {
            anchors.centerIn: parent

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Math.round((root.r.wpm || 0) * root.grow)
                color: Theme.onSurfaceColor
                renderType: Text.QtRendering
                font.pixelSize: root.inner * 0.65
                font.weight: Font.Black
                font.italic: true
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "WPM / " + Math.round(root.engine.targetWpm)
                color: Theme.onSurfaceVariantColor
                font.pixelSize: Theme.ui(12)
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.r.newBest === true ? "NEW RECORD" : root.passed ? "CLEAR" : "FAILED"
                color: root.passed ? Theme.primary : Theme.error
                font.pixelSize: Theme.ui(16)
                font.weight: Font.Black
                font.italic: true
            }
        }
    }

    Column {
        anchors.verticalCenter: dial.verticalCenter
        x: (dial.x - width) / 2
        spacing: Theme.sp8

        Stat {
            anchors.horizontalCenter: parent.horizontalCenter
            label: "ACCURACY"
            value: Math.round((root.r.acc || 0) * root.grow) + "%"
        }

        Stat {
            anchors.horizontalCenter: parent.horizontalCenter
            label: "TIME"
            value: (root.r.secs || 0).toFixed(1) + "s"
        }

        Stat {
            anchors.horizontalCenter: parent.horizontalCenter
            label: "ERRORS"
            value: String(root.r.errors || 0)
        }
    }

    Column {
        anchors.verticalCenter: dial.verticalCenter
        x: dial.x + dial.width + (root.width - dial.x - dial.width - width) / 2
        spacing: Theme.sp6

        Repeater {
            model: root.r.keys || []
            delegate: Column {
                id: key
                required property var modelData
                spacing: Theme.sp1

                Shape {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 110
                    height: 110
                    preferredRendererType: Shape.CurveRenderer

                    Arc {
                        radius: 50
                        sweep: 360
                        tint: Theme.level3
                    }
                    Arc {
                        radius: 50
                        sweep: 360 * key.modelData.acc * root.grow
                        tint: key.modelData.acc >= 0.9 ? Theme.primary : Theme.error
                    }
                    Arc {
                        radius: 38
                        sweep: 360 * Math.min(1, key.modelData.wpm / root.engine.targetWpm) * root.grow
                        tint: Theme.tertiary
                    }

                    Text {
                        anchors.centerIn: parent
                        text: key.modelData.label
                        color: Theme.onSurfaceColor
                        font.pixelSize: Theme.ui(28)
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Math.round(key.modelData.acc * 100) + "%  ·  " + Math.round(key.modelData.wpm) + " wpm  ·  " + Math.min(key.modelData.tries, 15) + "/15"
                    color: Theme.onSurfaceVariantColor
                    font.pixelSize: Theme.ui(11)
                }
            }
        }
    }

    Item {
        id: button
        property real pop: area.containsMouse ? 1 : 0

        width: 220
        height: 110
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        scale: 1 + pop * 0.08

        Behavior on pop {
            NumberAnimation {
                duration: Theme.durMed
                easing.type: Easing.OutBack
            }
        }

        Burst {
            tint: Theme.primaryContainer
            rotation: 7 + button.pop * 8
            scale: 1.12
        }

        Burst {
            tint: Theme.primary
        }

        Text {
            anchors.centerIn: parent
            rotation: -6
            text: root.passed ? "NEXT" : "RETRY"
            color: Theme.onPrimaryColor
            font.pixelSize: Theme.ui(24)
            font.weight: Font.Black
            font.italic: true
        }

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.next()
        }
    }

    component Burst: Shape {
        id: burst
        property color tint
        width: 220
        height: 110
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: -1
            fillColor: burst.tint
            PathPolyline {
                path: [Qt.point(0, 34), Qt.point(52, 30), Qt.point(46, 4), Qt.point(96, 22), Qt.point(138, 0), Qt.point(146, 27), Qt.point(214, 14), Qt.point(180, 50), Qt.point(220, 72), Qt.point(164, 76), Qt.point(176, 108), Qt.point(118, 86), Qt.point(70, 110), Qt.point(66, 82), Qt.point(10, 92), Qt.point(38, 62), Qt.point(0, 34)]
            }
        }
    }
}
