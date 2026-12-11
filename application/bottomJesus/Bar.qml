import QtQuick
import rawdogg

Item {
    id: root

    required property TypingController engine
    property real radius: 15
    property color colour: Theme.level3

    readonly property real buttonSize: 40
    readonly property real notchPadding: 4
    readonly property real notchRadiusBottom: buttonSize / 2 + notchPadding
    readonly property real edgeInset: notchPadding + 6
    readonly property real fullFloorY: Math.min(height, height / 2 + radius / 2 + buttonSize / 2 + notchPadding)
    readonly property real cc: fullFloorY - notchPadding - buttonSize / 2
    readonly property real fullDepth: Math.max(0, fullFloorY - radius)
    readonly property bool hot: pill.hovered || popup.hovered || bridgeHover.hovered

    property bool notchOpen: hot
    property real notchProgress: notchOpen ? 1 : 0
    property real streakProgress: streakPill.hovered ? 1 : 0
    readonly property real streakRestDepth: Math.min(fullDepth, streakPill.restHeight + notchPadding)

    Behavior on notchProgress {
        enabled: root.notchOpen
        SpringAnimation {
            spring: 4
            damping: 0.25
            epsilon: 0.25
        }
    }

    Behavior on streakProgress {
        NumberAnimation {
            duration: Theme.durSlow
            easing.type: Easing.OutCubic
        }
    }

    NotchShape {
        anchors.fill: parent
        radius: root.radius
        depth: root.fullDepth * root.notchProgress
        cutL: pill.x - root.notchPadding
        cutR: pill.x + pill.width + root.notchPadding
        notchRadiusBottom: root.notchRadiusBottom
        depth2: root.streakRestDepth + (root.fullDepth - root.streakRestDepth) * root.streakProgress
        cutL2: streakPill.x - root.notchPadding
        cutR2: streakPill.x + streakPill.width + root.notchPadding
        notchRadiusBottom2: streakPill.radius + root.notchPadding
        fill: root.colour
        stroke: Theme.outlineVariant
    }

    Item {
        id: bridge
        visible: root.notchOpen
        x: popup.x
        width: popup.width
        y: popup.y + popup.height
        height: Math.max(0, pill.y - y)

        HoverHandler {
            id: bridgeHover
        }
    }

    GoalPill {
        id: pill
        engine: root.engine
        colour: root.colour
        lit: root.notchOpen
        height: root.buttonSize
        x: root.edgeInset
        y: Math.round(root.cc - height / 2)
    }

    GoalPopup {
        id: popup
        engine: root.engine
        shown: root.notchOpen
        anchorX: pill.x - root.notchPadding + (pill.width + root.notchPadding * 2) / 2
        baseY: root.radius
        gap: 10
    }

    StreakPill {
        id: streakPill
        engine: root.engine
        colour: root.colour
        progress: root.streakProgress
        availableWidth: root.width - root.edgeInset * 2
        x: root.width - root.edgeInset - width
        y: Math.round(root.cc + root.buttonSize / 2 - height)
    }
}
