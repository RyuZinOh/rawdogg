import QtQuick
import rawdogg

Item {
    id: root
    required property TypingController engine

    height: 40

    Text {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.onSurfaceVariantColor
        font.pixelSize: 12 * Theme.uiScale
        font.family: Theme.fontFamily
        text: root.engine.gateSummary
    }

    Row {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 12

        Text {
            font.family: Theme.uiFamily
            anchors.verticalCenter: parent.verticalCenter
            text: "TARGET"
            color: Theme.onSurfaceVariantColor
            font.pixelSize: 11 * Theme.uiScale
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
            font.pixelSize: 14 * Theme.uiScale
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
            font.pixelSize: 11 * Theme.uiScale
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
            font.pixelSize: 14 * Theme.uiScale
        }
        StepText {
            text: "+"
            onClicked: root.engine.dailyGoal += 5
        }
    }
}
