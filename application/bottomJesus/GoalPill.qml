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
    border.color: Theme.outlineVariant

    HoverHandler {
        id: hover
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.sp2

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Math.round(root.engine.targetWpm) + " wpm"
            color: root.lit ? Theme.primary : Theme.onSurfaceColor
            font.pixelSize: Theme.ui(14)

            Behavior on color {
                ColorAnimation {
                    duration: Theme.durMed
                }
            }
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 1
            height: 16
            color: Theme.outlineVariant
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Math.round(root.engine.dailyGoal) + " min"
            color: root.lit ? Theme.primary : Theme.onSurfaceColor
            font.pixelSize: Theme.ui(14)

            Behavior on color {
                ColorAnimation {
                    duration: Theme.durMed
                }
            }
        }
    }
}
