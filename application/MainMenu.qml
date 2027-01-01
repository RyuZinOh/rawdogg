pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import rawdogg

FocusScope {
    id: root

    property int current: 0
    property bool locked: false
    readonly property real fs: Math.min(height * 0.065, width * 0.04)
    readonly property real rowH: fs * 1.7

    readonly property var items: [
        {
            label: "Training",
            glyph: "क",
            num: "१",
            ready: true
        },
        {
            label: "Freestyle",
            glyph: "ख",
            num: "२",
            ready: true
        },
        {
            label: "Statistics",
            glyph: "ग",
            num: "३",
            ready: true
        },
        {
            label: "Settings",
            glyph: "घ",
            num: "४",
            ready: true
        },
        {
            label: "Exit",
            glyph: "ङ",
            num: "५",
            ready: true
        }
    ]

    signal training
    signal statistics
    signal quit
    signal settings
    signal freestyle

    function activate() {
        if (locked)
            return;
        const label = items[current].label;
        if (label === "Training")
            training();
        else if (label === "Statistics")
            statistics();
        else if (label === "Settings")
            settings();
        else if (label === "Freestyle")
            freestyle();
        else if (label === "Exit")
            quit();
    }
    function move(d) {
        current = (current + d + items.length) % items.length;
    }

    onCurrentChanged: glyphAnim.restart()

    Keys.onPressed: e => {
        e.accepted = true;
        if (locked)
            return;
        if (e.key === Qt.Key_Up || e.key === Qt.Key_K)
            move(-1);
        else if (e.key === Qt.Key_Down || e.key === Qt.Key_J)
            move(1);
        else if (!e.isAutoRepeat && (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space))
            activate();
    }

    ShaderEffect {
        anchors.fill: parent
        property real sel: root.current
        property size resolution: Qt.size(width, height)
        property color base: Theme.level0
        property color accent: Theme.primary
        fragmentShader: "qrc:/qt/qml/rawdogg/shaders/menu.frag.qsb"

        Behavior on sel {
            NumberAnimation {
                duration: Theme.durSlow
                easing.type: Easing.OutCubic
            }
        }
    }

    Text {
        id: big
        x: root.width * 0.8 - width / 2
        anchors.verticalCenter: parent.verticalCenter
        text: root.items[root.current].glyph
        color: Theme.onPrimaryColor
        renderType: Text.QtRendering
        font.pixelSize: root.height * 0.5
        font.weight: Font.Black

        ParallelAnimation {
            id: glyphAnim
            NumberAnimation {
                target: big
                property: "opacity"
                from: 0
                to: 1
                duration: Theme.durSlow
            }
            NumberAnimation {
                target: big
                property: "scale"
                from: 0.9
                to: 1
                duration: Theme.durSlow
                easing.type: Easing.OutBack
            }
        }
    }

    Text {
        x: root.width * 0.08
        y: root.height * 0.08
        text: "rawdogg"
        color: Theme.primary
        renderType: Text.QtRendering
        font.pixelSize: root.fs * 0.8
        font.weight: Font.Black
        font.letterSpacing: 4
    }

    Item {
        x: root.width * 0.08
        anchors.verticalCenter: parent.verticalCenter
        width: root.fs * 9
        height: root.rowH * root.items.length

        Shape {
            id: blade
            y: root.current * root.rowH
            width: parent.width
            height: root.rowH * 0.86
            preferredRendererType: Shape.CurveRenderer

            Behavior on y {
                NumberAnimation {
                    duration: Theme.durMed
                    easing.type: Easing.OutBack
                }
            }

            ShapePath {
                strokeWidth: -1
                fillColor: Theme.primary
                PathPolyline {
                    path: [Qt.point(0, 0), Qt.point(blade.width, 0), Qt.point(blade.width - blade.height * 0.5, blade.height), Qt.point(-blade.height * 0.5, blade.height), Qt.point(0, 0)]
                }
            }
        }

        Repeater {
            model: root.items
            delegate: Item {
                id: entry
                required property var modelData
                required property int index
                readonly property bool on: root.current === index
                readonly property color ink: on ? Theme.onPrimaryColor : Theme.onSurfaceColor

                y: index * root.rowH
                width: parent.width
                height: root.rowH * 0.86

                Row {
                    x: entry.on ? root.fs * 0.6 : root.fs * 0.2
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: root.fs * 0.5

                    Behavior on x {
                        NumberAnimation {
                            duration: Theme.durMed
                            easing.type: Easing.OutCubic
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: entry.modelData.num
                        color: entry.ink
                        opacity: 0.6
                        font.pixelSize: root.fs * 0.55
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: entry.modelData.label
                        color: entry.ink
                        renderType: Text.QtRendering
                        font.pixelSize: root.fs
                        font.weight: entry.on ? Font.Black : Font.Medium
                        font.italic: entry.on
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !entry.modelData.ready
                        text: "soon"
                        color: entry.ink
                        opacity: 0.6
                        font.pixelSize: root.fs * 0.35
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: root.current = entry.index
                    onClicked: {
                        root.current = entry.index;
                        root.activate();
                    }
                }
            }
        }
    }
}
