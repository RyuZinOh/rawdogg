import QtQuick
import rawdogg

Rectangle {
    id: root

    required property TypingController engine

    readonly property int minTries: 15
    readonly property real minAcc: 0.90

    property bool shown: false
    property bool passed: true
    property bool needTries: false
    property var cells: []
    property var snap: []
    property int autoHideMs: 0
    property real slide: shown ? 1 : 0

    function span(ok, value, rest) {
        const c = (ok ? Theme.primary : Theme.error).toString();
        const d = Theme.onSurfaceVariantColor.toString();
        return "<font color=\"" + c + "\">" + value + "</font> <font color=\"" + d + "\">" + rest + "</font>";
    }

    function show() {
        passed = engine.lastPassed;
        const src = passed ? snap : engine.strip.filter(u => u.focus);
        needTries = src.some(u => u.tries < minTries);
        const out = [];
        for (const u of src) {
            out.push({
                glyph: true,
                text: u.label
            });
            out.push({
                glyph: false,
                text: span(u.tries > 0 && u.acc >= minAcc, Math.round(u.acc * 100) + "%", "/ " + Math.round(minAcc * 100) + "% accuracy")
            });
            out.push({
                glyph: false,
                text: span(u.wpm > 0 && u.wpm >= engine.targetWpm, Math.round(u.wpm), "/ " + Math.round(engine.targetWpm) + " wpm")
            });
            if (needTries)
                out.push({
                    glyph: false,
                    text: span(u.tries >= minTries, u.tries, "/ " + minTries + " tries")
                });
        }
        cells = out;
        shown = true;
        if (autoHideMs > 0)
            hideTimer.restart();
    }

    function dismiss() {
        hideTimer.stop();
        shown = false;
    }

    width: Math.min(parent.width - Theme.sp8 * 2, body.implicitWidth + Theme.sp4 * 2)
    height: body.implicitHeight + Theme.sp3 * 2
    x: parent.width + Theme.sp4 - slide * (width + Theme.sp4 + Theme.sp5)
    y: Theme.sp5
    radius: Theme.radiusMd
    color: Theme.level3
    border.width: 1
    border.color: Theme.outlineVariant
    visible: shown || slide > 0.001
    z: 100

    Behavior on slide {
        SpringAnimation {
            spring: 3
            damping: 0.35
            epsilon: 0.001
        }
    }

    Connections {
        target: root.engine
        function onProgressChanged() {
            if (root.engine.training)
                root.snap = root.engine.strip.filter(u => u.focus);
        }
    }

    Timer {
        id: hideTimer
        interval: root.autoHideMs
        onTriggered: root.shown = false
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: root.dismiss()
    }

    Column {
        id: body
        x: Theme.sp4
        y: Theme.sp3
        spacing: Theme.sp2

        Grid {
            columns: root.needTries ? 4 : 3
            columnSpacing: Theme.sp5
            rowSpacing: Theme.sp1

            Repeater {
                model: root.cells

                delegate: Item {
                    id: cell

                    required property var modelData

                    implicitWidth: cell.modelData.glyph ? glyphText.implicitWidth : valueText.implicitWidth
                    implicitHeight: Math.max(glyphText.implicitHeight, valueText.implicitHeight)

                    Text {
                        id: glyphText
                        visible: cell.modelData.glyph
                        anchors.verticalCenter: parent.verticalCenter
                        text: cell.modelData.text
                        color: Theme.onSurfaceColor
                        font.pixelSize: Theme.ui(15)
                    }

                    Text {
                        id: valueText
                        visible: !cell.modelData.glyph
                        anchors.verticalCenter: parent.verticalCenter
                        textFormat: Text.StyledText
                        text: cell.modelData.text
                        color: Theme.onSurfaceColor
                        font.pixelSize: Theme.ui(14)
                    }
                }
            }
        }

        Text {
            text: root.passed ? "Passed" : "Failed"
            color: root.passed ? Theme.primary : Theme.error
            font.pixelSize: Theme.ui(14)
            font.bold: true
        }
    }
}
