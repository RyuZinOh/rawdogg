import QtQuick
import rawdogg

Item {
    id: root
    required property TypingController engine
    signal layoutClicked

    height: 56

    Row {
        spacing: 40

        StatBlock {
            label: "Speed"
            value: Math.round(root.engine.wpm).toString()
            sub: "wpm"
        }
        StatBlock {
            label: "Average"
            value: root.engine.avgWpm.toFixed(1)
            sub: (root.engine.wpmDelta >= 0 ? "↑ " : "↓ ") + Math.abs(root.engine.wpmDelta).toFixed(1)
            tint: root.engine.wpmDelta >= 0 ? Theme.primary : Theme.error
        }
        StatBlock {
            label: "Accuracy"
            value: root.engine.avgAcc.toFixed(1) + "%"
            sub: (root.engine.accDelta >= 0 ? "↑ " : "↓ ") + Math.abs(root.engine.accDelta).toFixed(2)
            tint: root.engine.accDelta >= 0 ? Theme.primary : Theme.error
        }
        StatBlock {
            label: "Errors"
            value: root.engine.errors.toString()
            tint: root.engine.errors > 0 ? Theme.error : Theme.onSurfaceVariantColor
        }
    }

    Column {
        anchors.right: parent.right
        spacing: 6

        Rectangle {
            anchors.right: parent.right
            width: pill.implicitWidth + 24
            height: 30
            radius: 15
            color: pillArea.containsMouse ? Theme.surfaceContainerLow : "transparent"
            border.width: 1
            border.color: Theme.outlineVariant

            Text {
                id: pill
                anchors.centerIn: parent
                text: root.engine.layoutLabel + "  ▾"
                color: Theme.onSurfaceColor
                font.family: Theme.uiFamily
                font.pixelSize: 13 * Theme.uiScale
            }
            MouseArea {
                id: pillArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.layoutClicked()
            }
        }
    }
}
