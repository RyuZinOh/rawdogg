pragma ComponentBehavior: Bound
import QtQuick
import rawdogg

Item {
    id: root
    required property TypingController engine
    readonly property int fontSize: Math.round(Math.max(36, Math.min(60, height / 4)))

    Item {
        id: card
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        readonly property var typedAs: root.engine.clusterTyped
        readonly property real footerHeight: 30
        readonly property int idx: root.engine.clusterIndex
        readonly property int count: root.engine.clusters.length
        readonly property var marks: root.engine.clusterStates
        property var words: []
        property Item currentItem: null
        property bool caretReady: false

        implicitHeight: root.fontSize * 3.2 + footerHeight
        height: implicitHeight

        function rebuild() {
            const c = root.engine.clusters;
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
                Qt.callLater(() => card.caretReady = true);
        }

        onCurrentItemChanged: placeCaret()
        Component.onCompleted: rebuild()

        Connections {
            target: root.engine
            function onTargetChanged() {
                card.rebuild();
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
                onPositioningComplete: card.placeCaret()

                Repeater {
                    model: card.words
                    delegate: Row {
                        id: wordRow
                        required property var modelData

                        Repeater {
                            model: wordRow.modelData.items
                            delegate: Text {
                                id: cl
                                required property var modelData
                                readonly property int gi: modelData.gi
                                readonly property int st: card.marks[gi] || 0
                                readonly property string shownAs: card.typedAs[gi] || ""
                                readonly property bool inWord: card.idx >= modelData.w0 && card.idx <= modelData.w1
                                readonly property bool isCurrent: gi === card.idx

                                text: st === 2 && shownAs !== "" ? shownAs : modelData.text
                                width: Math.max(tmOrig.advanceWidth, tm.advanceWidth) > 0 ? Math.max(tmOrig.advanceWidth, tm.advanceWidth) : Math.round(root.fontSize * 0.28)
                                height: Math.round(root.fontSize * 1.3)
                                font.pixelSize: root.fontSize
                                color: st === 2 ? Theme.error : st === 1 ? Theme.primary : inWord ? Theme.onSurfaceVariantColor : Theme.outline

                                TextMetrics {
                                    id: tm
                                    font: cl.font
                                    text: cl.text
                                }
                                TextMetrics {
                                    id: tmOrig
                                    font: cl.font
                                    text: cl.modelData.text
                                }

                                Behavior on color {
                                    ColorAnimation {
                                        duration: Theme.durFast
                                    }
                                }

                                onIsCurrentChanged: if (isCurrent)
                                    card.currentItem = cl
                                Component.onCompleted: if (isCurrent)
                                    card.currentItem = cl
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
                visible: card.currentItem !== null && card.idx < card.count

                Behavior on x {
                    enabled: card.caretReady
                    SpringAnimation {
                        spring: 5
                        damping: 0.5
                        epsilon: 0.25
                    }
                }
                Behavior on y {
                    enabled: card.caretReady
                    SpringAnimation {
                        spring: 5
                        damping: 0.5
                        epsilon: 0.25
                    }
                }
            }
        }

        Text {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            visible: !root.engine.typable
            color: Theme.error
            font.pixelSize: Theme.ui(16)
            text: "not typable on this layout: " + root.engine.unreachable
        }
    }
}
