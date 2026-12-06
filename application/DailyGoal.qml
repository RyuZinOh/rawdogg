import QtQuick
import rawdogg

Item {
    id: root
    required property TypingController engine

    readonly property real frac: Math.min(1, engine.dailyMinutes / Math.max(1, engine.dailyGoal))

    implicitHeight: 24

    Text {
        id: label
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: 90
        text: "Daily goal"
        color: Theme.onSurfaceVariantColor
        font.family: Theme.uiFamily
        font.pixelSize: 13 * Theme.uiScale
    }

    Text {
        id: value
        anchors.left: label.right
        anchors.verticalCenter: parent.verticalCenter
        width: 130
        text: Math.round(root.frac * 100) + "% / " + Math.round(root.engine.dailyGoal) + " min"
        color: Theme.onSurfaceColor
        font.family: Theme.uiFamily
        font.pixelSize: 13 * Theme.uiScale
    }

    Rectangle {
        id: track
        anchors.left: value.right
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(420, parent.width - label.width - value.width)
        height: 7
        radius: 3.5
        color: Theme.surfaceContainer

        Rectangle {
            width: Math.max(parent.height, parent.width * root.frac)
            height: parent.height
            radius: 3.5
            color: root.frac >= 1 ? Theme.primary : Theme.primary
            visible: root.engine.dailyMinutes > 0
            Behavior on width {
                NumberAnimation {
                    duration: 300
                    easing.type: Easing.OutCubic
                }
            }
        }
    }
}
