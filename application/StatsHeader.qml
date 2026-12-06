import QtQuick
import rawdogg

Item {
    id: root

    required property TypingController engine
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
}
