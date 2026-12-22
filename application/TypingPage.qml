pragma ComponentBehavior: Bound
import QtQuick
import rawdogg

Item {
    id: root
    required property TypingController engine
    readonly property int fontSize: Math.round(Math.max(36, Math.min(60, height / 4)))

    Item {
        id: card
        readonly property real footerHeight: 30
        property var currentItem: null
        property bool caretReady: false
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        implicitHeight: root.fontSize * 3.2 + footerHeight
        height: implicitHeight

        function placeCaret() {
            if (!currentItem)
                return;
            const p = currentItem.mapToItem(stage, 0, 0);
            caret.x = p.x - 1 + currentItem.width * currentItem.partial.length / currentItem.glyph.length;
            caret.y = p.y + (currentItem.height - caret.height) / 2;
            if (!caretReady)
                Qt.callLater(() => card.caretReady = true);
        }
        onCurrentItemChanged: placeCaret()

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
                    model: root.engine.words
                    delegate: Row {
                        id: wordRow
                        required property QtObject items

                        Repeater {
                            model: wordRow.items
                            delegate: Text {
                                id: cl
                                required property string glyph
                                required property int mark
                                required property string shownAs
                                required property string partial
                                required property bool isCurrent
                                required property bool inWord
                                // font.family: "Noto Sans Devanagari"
                                // font.hintingPreference: Font.PreferNoHinting
                                text: mark === 2 && shownAs !== "" ? shownAs : glyph
                                width: Math.max(tmOrig.advanceWidth, tm.advanceWidth) > 0 ? Math.max(tmOrig.advanceWidth, tm.advanceWidth) : Math.round(root.fontSize * 0.28)
                                height: Math.round(root.fontSize * 1.3)
                                font.pixelSize: root.fontSize
                                color: mark === 2 ? Theme.error : mark === 1 ? Theme.primary : inWord ? Theme.onSurfaceVariantColor : Theme.outline

                                TextMetrics {
                                    id: tm
                                    font: cl.font
                                    text: cl.text
                                }
                                TextMetrics {
                                    id: tmOrig
                                    font: cl.font
                                    text: cl.glyph
                                }
                                TextMetrics {
                                    id: tmPart
                                    font: cl.font
                                    text: cl.partial
                                }
                                Text {
                                    visible: cl.partial !== "" && cl.mark !== 2
                                    text: cl.partial
                                    font: cl.font
                                    color: Theme.primary
                                    x: cl.glyph.includes("\u093F") && !cl.partial.includes("\u093F") ? tmOrig.advanceWidth - tmPart.advanceWidth : 0
                                }

                                onPartialChanged: if (isCurrent)
                                    card.placeCaret()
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
                visible: card.currentItem !== null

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
