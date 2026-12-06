import QtQuick
import rawdogg

Item {
    id: root
    required property TypingController engine
    signal layoutClicked

    height: 48

    Row {
        spacing: 48

        StatBlock {
            label: "Speed"
            value: Math.round(root.engine.wpm).toString()
            sub: "wpm"
        }
        StatBlock {
            label: "Average"
            value: root.engine.avgWpm.toFixed(1)
            sub: (root.engine.wpmDelta >= 0 ? "↑ " : "↓ ") + Math.abs(root.engine.wpmDelta).toFixed(1)
            tint: root.engine.wpmDelta >= 0 ? Theme.typedText : Theme.errorText
        }
        StatBlock {
            label: "Accuracy"
            value: root.engine.avgAcc.toFixed(1) + "%"
            sub: (root.engine.accDelta >= 0 ? "↑ " : "↓ ") + Math.abs(root.engine.accDelta).toFixed(2)
            tint: root.engine.accDelta >= 0 ? Theme.typedText : Theme.errorText
        }
        StatBlock {
            label: "Errors"
            value: root.engine.errors.toString()
            tint: root.engine.errors > 0 ? Theme.errorText : Theme.statusText
        }
    }

    Column {
        anchors.right: parent.right
        spacing: 2

        StepText {
            anchors.right: parent.right
            text: root.engine.layoutLabel + "  ▾"
            font.pixelSize: 14 * Theme.uiScale
            onClicked: root.layoutClicked()
        }

        Text {
            font.family: Theme.uiFamily
            anchors.right: parent.right
            visible: root.engine.training
            text: root.engine.phaseLabel
            color: Theme.statusText
            font.pixelSize: 13 * Theme.uiScale
        }
        Text {
            font.family: Theme.uiFamily
            anchors.right: parent.right
            text: root.engine.dailyMinutes.toFixed(1) + " / " + Math.round(root.engine.dailyGoal) + " min today"
            color: Theme.statusText
            font.pixelSize: 13 * Theme.uiScale
        }
    }
}
