import QtQuick
import rawdogg

Rectangle {
    id: root
    required property TypingController engine
    property color colour: Theme.level3
    property bool lit: false
    readonly property bool hovered: hover.hovered

    width: row.implicitWidth + 32
    radius: height / 2
    color: colour
    border.width: 1
    border.color: lit ? Theme.primary : Theme.outlineVariant

    Behavior on border.color {
        ColorAnimation {
            duration: Theme.durMed
        }
    }

    HoverHandler {
        id: hover
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.sp2

        Readout {
            anchors.verticalCenter: parent.verticalCenter
            value: Math.round(root.engine.targetWpm)
            unit: "wpm"
            lit: root.lit
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 1
            height: 16
            color: Theme.outlineVariant
        }
        Readout {
            anchors.verticalCenter: parent.verticalCenter
            value: Math.round(root.engine.dailyGoal)
            unit: "min"
            lit: root.lit
        }
    }
}
