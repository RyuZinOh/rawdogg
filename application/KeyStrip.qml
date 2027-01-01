pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import rawdogg

Item {
    id: root

    required property TypingController engine
    property Chip tipChip: null
    property bool tipShown: false

    implicitHeight: flow.implicitHeight

    function showTip(chip: Chip) {
        hideTimer.stop();
        tipChip = chip;
        tipShown = true;
    }

    function hideTip(chip: Chip) {
        if (tipChip === chip)
            hideTimer.restart();
    }

    onVisibleChanged: if (!visible) {
        hideTimer.stop();
        tipShown = false;
    }

    Timer {
        id: hideTimer
        interval: 150
        onTriggered: root.tipShown = false
    }

    component Chip: Item {
        id: self

        required property string label
        required property bool locked
        required property bool passed
        required property bool focused
        required property int tries
        required property real acc
        required property real wpm
        property real targetWpm: 1
        readonly property real ratio: tries === 0 ? 0 : Math.min(1, wpm / Math.max(1, targetWpm))
        readonly property real strength: tries === 0 ? 0 : 0.12 + 0.88 * ratio
        readonly property bool hovered: hover.hovered
        property color fill: locked ? "transparent" : passed ? Theme.primary : Qt.tint(Theme.level2, Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, strength * 0.7))

        y: (48 - height) / 2
        width: focused ? 42 : 32
        height: Math.round(width * 1.12)
        scale: hovered ? 1.15 : 1

        Behavior on width {
            NumberAnimation {
                duration: Theme.durMed
                easing.type: Easing.OutBack
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: Theme.durFast
                easing.type: Easing.OutBack
            }
        }
        Behavior on fill {
            ColorAnimation {
                duration: Theme.durMed
            }
        }

        HoverHandler {
            id: hover
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeWidth: self.focused ? 3 : 1
                strokeColor: self.focused ? Theme.primary : self.locked ? Qt.alpha(Theme.outlineVariant, 0.6) : Theme.outlineVariant
                fillColor: self.fill

                PathPolyline {
                    path: [Qt.point(self.width / 2, 0), Qt.point(self.width, self.height * 0.25), Qt.point(self.width, self.height * 0.75), Qt.point(self.width / 2, self.height), Qt.point(0, self.height * 0.75), Qt.point(0, self.height * 0.25), Qt.point(self.width / 2, 0)]
                }
            }
        }

        Text {
            anchors.centerIn: parent
            text: self.label
            color: self.locked ? Theme.outline : self.passed ? Theme.onPrimaryColor : Theme.onSurfaceColor
            opacity: self.locked ? 0.5 : 1
            font.pixelSize: Math.round(self.width * 0.52)
            font.weight: self.focused ? Font.Black : Font.Normal
        }
    }

    Flow {
        id: flow
        width: parent.width
        spacing: Theme.sp6

        Repeater {
            model: root.engine.strip
            delegate: Column {
                id: grp

                required property string stageName
                required property QtObject units
                required property bool shown
                required property bool hasFocus

                visible: shown
                spacing: Theme.sp2

                Row {
                    spacing: Theme.sp3

                    Item {
                        width: title.implicitWidth + Theme.sp5
                        height: title.implicitHeight + 6

                        Rectangle {
                            id: tag
                            anchors.fill: parent
                            color: grp.hasFocus ? Theme.primary : Theme.level3
                            transform: Shear {
                                xAngle: -18
                                origin.y: tag.height
                            }
                        }

                        Text {
                            id: title
                            anchors.centerIn: parent
                            anchors.horizontalCenterOffset: 3
                            text: grp.stageName.toUpperCase()
                            color: grp.hasFocus ? Theme.onPrimaryColor : Theme.onSurfaceVariantColor
                            font.pixelSize: Theme.ui(11)
                            font.weight: Font.Black
                            font.italic: true
                        }
                    }

                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2

                        Repeater {
                            model: grp.units
                            delegate: Rectangle {
                                id: pip

                                required property bool passed
                                required property bool focused

                                width: 7
                                height: 8
                                color: passed ? Theme.primary : focused ? Theme.tertiary : Theme.level4
                                transform: Shear {
                                    xAngle: -18
                                    origin.y: pip.height
                                }
                            }
                        }
                    }
                }

                Row {
                    spacing: Theme.sp1
                    height: 48

                    Repeater {
                        model: grp.units
                        delegate: Chip {
                            id: chip
                            targetWpm: root.engine.targetWpm
                            onHoveredChanged: hovered ? root.showTip(chip) : root.hideTip(chip)
                        }
                    }
                }
            }
        }
    }

    Loader {
        id: tipLoader
        parent: Window.contentItem
        anchors.fill: parent
        z: 1000
        active: root.tipChip !== null
        visible: root.visible
        sourceComponent: Component {
            Item {
                id: ov

                property real ax: 0
                property real ay: 0
                property real cw: 0
                property real ch: 0

                function place() {
                    if (!root.tipChip)
                        return;
                    const p = root.tipChip.mapToItem(null, 0, 0);
                    ax = p.x;
                    ay = p.y;
                    cw = root.tipChip.width;
                    ch = root.tipChip.height;
                }

                onWidthChanged: place()
                onHeightChanged: place()
                Component.onCompleted: place()

                Connections {
                    target: root
                    function onTipChipChanged() {
                        ov.place();
                    }
                }

                Rectangle {
                    id: tip

                    readonly property Chip c: root.tipChip
                    readonly property string label: c ? c.label : ""
                    readonly property bool locked: c ? c.locked : false
                    readonly property bool passed: c ? c.passed : false
                    readonly property bool focused: c ? c.focused : false
                    readonly property int tries: c ? c.tries : 0
                    readonly property real acc: c ? c.acc : 0
                    readonly property real wpm: c ? c.wpm : 0
                    readonly property real wantW: tipCol.implicitWidth + Theme.sp3 * 2
                    readonly property real wantH: tipCol.implicitHeight + Theme.sp2 * 2
                    readonly property bool flipUp: ov.ay + ov.ch + 8 + wantH > ov.height - 8
                    property real enter: root.tipShown ? 1 : 0

                    width: wantW
                    height: wantH
                    x: Math.round(Math.max(8, Math.min(ov.ax + ov.cw / 2 - wantW / 2, ov.width - wantW - 8)))
                    y: Math.round(flipUp ? ov.ay - 8 - wantH + (1 - enter) * 4 : ov.ay + ov.ch + 8 - (1 - enter) * 4)
                    opacity: enter
                    visible: opacity > 0.01
                    radius: Theme.radiusMd
                    color: Theme.level3
                    border.width: 1
                    border.color: Theme.outlineVariant
                    clip: true

                    Behavior on enter {
                        NumberAnimation {
                            duration: Theme.durFast
                            easing.type: Easing.OutCubic
                        }
                    }
                    Behavior on width {
                        enabled: tip.opacity > 0.5
                        NumberAnimation {
                            duration: Theme.durMed
                            easing.type: Easing.OutCubic
                        }
                    }
                    Behavior on height {
                        enabled: tip.opacity > 0.5
                        NumberAnimation {
                            duration: Theme.durMed
                            easing.type: Easing.OutCubic
                        }
                    }
                    Behavior on x {
                        enabled: tip.opacity > 0.5
                        NumberAnimation {
                            duration: Theme.durMed
                            easing.type: Easing.OutCubic
                        }
                    }
                    Behavior on y {
                        enabled: tip.opacity > 0.5 && root.tipShown
                        NumberAnimation {
                            duration: Theme.durMed
                            easing.type: Easing.OutCubic
                        }
                    }

                    Column {
                        id: tipCol
                        x: Theme.sp3
                        y: Theme.sp2
                        spacing: 2

                        Row {
                            spacing: Theme.sp2

                            Text {
                                text: tip.label
                                color: Theme.onSurfaceColor
                                font.pixelSize: Theme.ui(16)
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: tip.locked ? "LOCKED" : tip.passed ? "PASSED" : tip.focused ? "TRAINING" : ""
                                color: tip.passed ? Theme.primary : Theme.onSurfaceVariantColor
                                font.pixelSize: Theme.ui(12)
                                visible: text !== ""
                            }
                        }
                        Text {
                            visible: !tip.locked
                            text: tip.tries === 0 ? "No attempts yet" : "Tries  " + tip.tries
                            color: Theme.onSurfaceVariantColor
                            font.pixelSize: Theme.ui(14)
                        }
                        Text {
                            visible: !tip.locked && tip.tries > 0
                            text: "Accuracy  " + Math.round(tip.acc * 100) + "%"
                            color: tip.acc < 0.90 ? Theme.error : Theme.onSurfaceVariantColor
                            font.pixelSize: Theme.ui(14)
                        }
                        Text {
                            visible: !tip.locked && tip.tries > 0
                            text: "Speed  " + Math.round(tip.wpm) + " / " + Math.round(root.engine.targetWpm) + " wpm"
                            color: tip.wpm >= root.engine.targetWpm ? Theme.primary : Theme.onSurfaceVariantColor
                            font.pixelSize: Theme.ui(14)
                        }
                        Text {
                            visible: tip.locked
                            text: "Pass earlier phases to unlock"
                            color: Theme.onSurfaceVariantColor
                            font.pixelSize: Theme.ui(14)
                        }
                    }
                }
            }
        }
    }
}
