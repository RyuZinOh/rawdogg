import QtQuick
import rawdogg

Item {
    id: root
    required property TypingController engine

    height: 40

    Row {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 12

        Text {
            font.family: Theme.uiFamily
            anchors.verticalCenter: parent.verticalCenter
            text: "TARGET"
            color: Theme.onSurfaceVariantColor
            font.pixelSize: Theme.ui(11)
            font.letterSpacing: 1.5
        }
        StepText {
            text: "−"
            onClicked: root.engine.targetWpm -= 5
        }
        Text {
            font.family: Theme.uiFamily
            anchors.verticalCenter: parent.verticalCenter
            text: Math.round(root.engine.targetWpm) + " wpm"
            color: Theme.onSurfaceColor
            font.pixelSize: Theme.ui(14)
        }
        StepText {
            text: "+"
            onClicked: root.engine.targetWpm += 5
        }

        Item {
            width: 16
            height: 1
        }

        Text {
            font.family: Theme.uiFamily
            anchors.verticalCenter: parent.verticalCenter
            text: "GOAL"
            color: Theme.onSurfaceVariantColor
            font.pixelSize: Theme.ui(11)
            font.letterSpacing: 1.5
        }
        StepText {
            text: "−"
            onClicked: root.engine.dailyGoal -= 5
        }
        Text {
            font.family: Theme.uiFamily
            anchors.verticalCenter: parent.verticalCenter
            text: Math.round(root.engine.dailyGoal) + " min"
            color: Theme.onSurfaceColor
            font.pixelSize: Theme.ui(14)
        }
        StepText {
            text: "+"
            onClicked: root.engine.dailyGoal += 5
        }
    }
}
