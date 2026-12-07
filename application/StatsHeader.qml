import QtQuick
import QtQuick.Layouts
import rawdogg

Item {
    id: root

    required property TypingController engine
    readonly property real frac: Math.min(1, engine.dailyMinutes / Math.max(1, engine.dailyGoal))
    readonly property bool done: frac >= 1

    implicitHeight: col.implicitHeight

    Column {
        id: col
        width: parent.width
        spacing: Theme.sp3

        RowLayout {
            spacing: Theme.sp8

            StatBlock {
                big: true
                label: "Speed"
                value: Math.round(root.engine.wpm).toString()
                sub: "wpm"
                Layout.alignment: Qt.AlignBottom
            }

            StatBlock {
                label: "Average"
                value: root.engine.avgWpm.toFixed(1)
                sub: (root.engine.wpmDelta >= 0 ? "↑ " : "↓ ") + Math.abs(root.engine.wpmDelta).toFixed(1)
                tint: root.engine.wpmDelta >= 0 ? Theme.primary : Theme.error
                Layout.alignment: Qt.AlignBottom
            }

            StatBlock {
                label: "Accuracy"
                value: root.engine.avgAcc.toFixed(1) + "%"
                sub: (root.engine.accDelta >= 0 ? "↑ " : "↓ ") + Math.abs(root.engine.accDelta).toFixed(2)
                tint: root.engine.accDelta >= 0 ? Theme.primary : Theme.error
                Layout.alignment: Qt.AlignBottom
            }

            StatBlock {
                label: "Errors"
                value: root.engine.errors.toString()
                tint: root.engine.errors > 0 ? Theme.error : Theme.onSurfaceVariantColor
                Layout.alignment: Qt.AlignBottom
            }
        }

        RowLayout {
            width: parent.width
            spacing: Theme.sp3

            Txt {
                role: "caption"
                text: "Today"
                color: Theme.onSurfaceVariantColor
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.maximumWidth: 360
                Layout.preferredHeight: 4
                radius: height / 2
                color: Theme.level3

                Rectangle {
                    width: Math.max(parent.height, parent.width * root.frac)
                    height: parent.height
                    radius: height / 2
                    color: root.done ? Theme.tertiary : Theme.primary
                    visible: root.engine.dailyMinutes > 0

                    Behavior on width {
                        NumberAnimation {
                            duration: Theme.durSlow
                            easing.type: Easing.OutCubic
                        }
                    }

                    Behavior on color {
                        ColorAnimation {
                            duration: Theme.durMed
                        }
                    }
                }
            }

            Txt {
                role: "caption"
                text: Math.round(root.engine.dailyMinutes) + " / " + Math.round(root.engine.dailyGoal) + " min"
                color: root.done ? Theme.tertiary : Theme.onSurfaceVariantColor
            }

            Item {
                Layout.fillWidth: true
            }
        }
    }
}
