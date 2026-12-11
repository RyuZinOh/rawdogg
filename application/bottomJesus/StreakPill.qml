import QtQuick
import rawdogg

Rectangle {
    id: root

    required property TypingController engine
    property color colour: Theme.level3
    property real progress: 0
    property real availableWidth: 800

    readonly property real restHeight: 40
    readonly property bool hovered: hover.hovered
    readonly property real pad: Theme.sp3
    readonly property real gap: 4
    readonly property int weeks: Math.max(1, Math.ceil(root.engine.activity.length / 7))
    readonly property real cell: Math.max(6, Math.min(20, (availableWidth - pad * 2 - grid.sideW - (weeks - 1) * gap) / weeks))
    readonly property real restWidth: readout.implicitWidth + 32
    readonly property real openWidth: grid.implicitWidth + pad * 2
    readonly property real openHeight: grid.implicitHeight + pad * 2

    width: restWidth + (openWidth - restWidth) * progress
    height: restHeight + (openHeight - restHeight) * progress
    radius: restHeight / 2 + (Theme.radiusLg - restHeight / 2) * progress
    color: colour
    clip: true
    border.width: 1
    border.color: Theme.outlineVariant

    HoverHandler {
        id: hover
    }

    Item {
        width: root.restWidth
        height: root.restHeight
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        opacity: Math.max(0, 1 - root.progress * 3)
        visible: opacity > 0.01

        Text {
            id: readout
            anchors.centerIn: parent
            text: root.engine.streak + " day streak"
            color: root.engine.practicedToday ? Theme.primary : Theme.onSurfaceVariantColor
            font.pixelSize: Theme.ui(14)

            Behavior on color {
                ColorAnimation {
                    duration: Theme.durMed
                }
            }
        }
    }

    Item {
        width: root.openWidth
        height: root.openHeight
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        opacity: Math.max(0, (root.progress - 0.5) * 2)
        visible: opacity > 0.01

        ActivityGrid {
            id: grid
            x: root.pad
            y: root.pad
            cells: root.engine.activity
            cell: root.cell
            gap: root.gap
            total: root.engine.activityTotal
            activeDays: root.engine.activeDays
            bestStreak: root.engine.bestStreak
            streak: root.engine.streak
        }
    }
}
