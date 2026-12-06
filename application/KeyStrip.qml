pragma ComponentBehavior: Bound
import QtQuick
import rawdogg

Flow {
    id: root
    required property TypingController engine

    spacing: 3

    Repeater {
        model: root.engine.strip

        delegate: Rectangle {
            id: chip
            required property var modelData
            readonly property real ratio: Math.min(1, modelData.wpm / Math.max(1, root.engine.targetWpm))

            width: 24
            height: 24
            radius: 4
            opacity: modelData.locked ? 0.3 : 1
            color: modelData.locked ? Theme.modCap : modelData.tries === 0 ? Theme.cap : Qt.hsla(0.02 + ratio * 0.3, 0.45, 0.5, 1)
            border.width: modelData.focus ? 2 : 0
            border.color: Theme.currentText

            Text {
                anchors.centerIn: parent
                text: chip.modelData.label
                color: chip.modelData.tries === 0 || chip.modelData.locked ? Theme.modCapText : Theme.background
                font.pixelSize: 13
                font.family: Theme.fontFamily
                font.underline: chip.modelData.passed
            }
        }
    }
}
