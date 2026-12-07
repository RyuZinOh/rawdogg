pragma ComponentBehavior: Bound
import QtQuick
import rawdogg

Item {
    id: root

    required property TypingController engine
    property real fontSize: 40
    readonly property real footerHeight: 84
    readonly property int idx: engine.clusterIndex
    readonly property int count: engine.clusters.length
    readonly property var marks: engine.clusterStates

    property var words: []
    property Item currentItem: null
    property bool caretReady: false

    implicitHeight: fontSize * 3.2 + footerHeight

    function rebuild() {
        const c = engine.clusters;
        const out = [];
        let cur = [];
        let start = 0;
        for (let i = 0; i < c.length; ++i) {
            cur.push({
                text: c[i],
                gi: i,
                w0: start,
                w1: 0
            });
            if (c[i] === " " || i === c.length - 1) {
                for (const it of cur)
                    it.w1 = i;
                out.push({
                    first: start,
                    items: cur
                });
                cur = [];
                start = i + 1;
            }
        }
        words = out;
    }

    function placeCaret() {
        if (!currentItem)
            return;
        const p = currentItem.mapToItem(stage, 0, 0);
        caret.x = p.x - 1;
        caret.y = p.y + (currentItem.height - caret.height) / 2;
        if (!caretReady)
            Qt.callLater(() => root.caretReady = true);
    }

    onCurrentItemChanged: placeCaret()
    Component.onCompleted: rebuild()

    Connections {
        target: root.engine

        function onTargetChanged() {
            root.rebuild();
        }
    }

    Item {
        id: stage
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: typingFlow.height

        Flow {
            id: typingFlow
            width: parent.width
            spacing: 0
            onPositioningComplete: root.placeCaret()

            Repeater {
                model: root.words

                delegate: Row {
                    id: wordRow

                    required property var modelData

                    Repeater {
                        model: wordRow.modelData.items

                        delegate: Text {
                            id: cl

                            required property var modelData
                            readonly property int gi: modelData.gi
                            readonly property int st: root.marks[gi] || 0
                            readonly property bool inWord: root.idx >= modelData.w0 && root.idx <= modelData.w1
                            readonly property bool isCurrent: gi === root.idx

                            text: modelData.text
                            width: tm.advanceWidth > 0 ? tm.advanceWidth : Math.round(root.fontSize * 0.28)
                            height: Math.round(root.fontSize * 1.3)
                            font.pixelSize: root.fontSize
                            font.family: Theme.fontFamily
                            color: st === 2 ? Theme.error : st === 1 ? Theme.primary : inWord ? Theme.onSurfaceVariantColor : Theme.outline

                            TextMetrics {
                                id: tm
                                font: cl.font
                                text: cl.text
                            }

                            Behavior on color {
                                ColorAnimation {
                                    duration: Theme.durFast
                                }
                            }

                            onIsCurrentChanged: if (isCurrent)
                                root.currentItem = cl
                            Component.onCompleted: if (isCurrent)
                                root.currentItem = cl
                        }
                    }
                }
            }
        }

        Rectangle {
            id: caret
            z: 1
            width: 3
            radius: width / 2
            height: Math.round(root.fontSize * 1.0)
            color: Theme.primary
            visible: root.currentItem !== null && root.idx < root.count

            Behavior on x {
                enabled: root.caretReady
                Spring {
                    spring: 5
                    damping: 0.5
                }
            }

            Behavior on y {
                enabled: root.caretReady
                Spring {
                    spring: 5
                    damping: 0.5
                }
            }
        }
    }

    Column {
        id: footer
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        spacing: Theme.sp1

        Txt {
            role: "body"
            visible: !root.engine.typable
            color: Theme.error
            text: "not typable on this layout: " + root.engine.unreachable
        }

        Txt {
            role: "caption"
            visible: root.engine.training && root.engine.lastResult !== ""
            color: root.engine.lastPassed ? Theme.onSurfaceColor : Theme.error
            opacity: 0.8
            text: root.engine.lastPassed ? root.engine.lastResult : "not passed: " + root.engine.lastResult
        }

        Txt {
            role: "caption"
            visible: root.engine.training
            color: Theme.onSurfaceVariantColor
            font.family: Theme.fontFamily
            lineHeight: 1.3
            text: root.engine.gateSummary
        }
    }
}
