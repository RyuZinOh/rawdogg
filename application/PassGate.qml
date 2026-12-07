pragma ComponentBehavior: Bound
import QtQuick
import rawdogg

Column {
    id: root

    required property TypingController engine

    readonly property int minTries: 15
    readonly property real minAcc: 0.90
    readonly property var units: engine.strip.filter(u => u.focus)

    readonly property real wKey: 40
    readonly property real wTries: Theme.ui(84)
    readonly property real wAcc: Theme.ui(104)
    readonly property real wSpeed: Theme.ui(120)

    spacing: Theme.sp1

    Row {
        Item {
            width: root.wKey
            height: 1
        }

        Txt {
            role: "overline"
            width: root.wTries
            text: "TRIES"
            color: Theme.onSurfaceVariantColor
            opacity: 0.7
        }

        Txt {
            role: "overline"
            width: root.wAcc
            text: "ACCURACY"
            color: Theme.onSurfaceVariantColor
            opacity: 0.7
        }

        Txt {
            role: "overline"
            width: root.wSpeed
            text: "SPEED"
            color: Theme.onSurfaceVariantColor
            opacity: 0.7
        }
    }

    Rectangle {
        width: root.wKey + root.wTries + root.wAcc + root.wSpeed
        height: 1
        color: Theme.outlineVariant
    }

    Repeater {
        model: root.units

        delegate: Row {
            id: line

            required property var modelData

            readonly property bool triesOk: modelData.tries >= root.minTries
            readonly property bool accOk: modelData.tries > 0 && modelData.acc >= root.minAcc
            readonly property bool speedOk: modelData.wpm > 0 && modelData.wpm >= root.engine.targetWpm
            readonly property bool accBad: modelData.tries > 0 && !accOk

            height: 28

            Text {
                width: root.wKey
                height: parent.height
                verticalAlignment: Text.AlignVCenter
                text: line.modelData.label
                color: line.triesOk && line.accOk && line.speedOk ? Theme.primary : Theme.onSurfaceColor
                font.pixelSize: Theme.ui(20)
                font.family: Theme.fontFamily
            }

            Txt {
                role: "label"
                width: root.wTries
                height: parent.height
                verticalAlignment: Text.AlignVCenter
                text: Math.min(line.modelData.tries, root.minTries) + " / " + root.minTries
                color: line.triesOk ? Theme.primary : Theme.onSurfaceColor
            }

            Txt {
                role: "label"
                width: root.wAcc
                height: parent.height
                verticalAlignment: Text.AlignVCenter
                text: Math.round(line.modelData.acc * 100) + " / " + Math.round(root.minAcc * 100) + "%"
                color: line.accOk ? Theme.primary : line.accBad ? Theme.error : Theme.onSurfaceColor
            }

            Txt {
                role: "label"
                width: root.wSpeed
                height: parent.height
                verticalAlignment: Text.AlignVCenter
                text: Math.round(line.modelData.wpm) + " / " + Math.round(root.engine.targetWpm) + " wpm"
                color: line.speedOk ? Theme.primary : Theme.onSurfaceColor
            }
        }
    }
}
