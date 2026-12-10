import QtQuick
import rawdogg

Rectangle {
    id: root
    required property TypingController engine
    property bool shown: false
    property real anchorX: 0
    property real baseY: 0
    property real gap: 10
    readonly property bool hovered: hover.hovered
    readonly property real pad: Theme.sp2
    readonly property bool present: shown || enter > 0.01
    property real enter: shown ? 1 : 0
    property bool settled: false
    property real w: content.implicitWidth + pad * 2
    property real h: content.implicitHeight + pad * 2

    width: present ? Math.max(0, w) : 0
    height: present ? Math.max(0, h) : 0
    x: Math.round(Math.max(8, Math.min(anchorX - width / 2, parent.width - width - 8)))
    y: Math.round(baseY - gap - height + (1 - enter) * 8)
    radius: Theme.radiusMd
    color: Theme.level3
    border.width: 1
    border.color: Theme.outlineVariant
    clip: true
    opacity: enter
    visible: present && width > 0.5 && height > 0.5

    onShownChanged: {
        if (shown)
            Qt.callLater(() => root.settled = root.shown);
        else
            settled = false;
    }

    Behavior on enter {
        enabled: root.shown
        NumberAnimation {
            duration: Theme.durMed
            easing.type: Easing.OutCubic
        }
    }
    Behavior on w {
        enabled: root.settled
        SpringAnimation {
            spring: 3
            damping: 0.4
            epsilon: 0.25
        }
    }
    Behavior on h {
        enabled: root.settled
        SpringAnimation {
            spring: 3
            damping: 0.4
            epsilon: 0.25
        }
    }

    HoverHandler {
        id: hover
    }

    Item {
        id: content
        implicitWidth: 280
        implicitHeight: col.implicitHeight + 16
        width: implicitWidth
        height: implicitHeight
        anchors.centerIn: parent

        Column {
            id: col
            x: Theme.sp2
            y: Theme.sp2
            width: parent.width - Theme.sp4
            spacing: Theme.sp4

            Stepper {
                title: "TARGET SPEED"
                unit: "wpm"
                value: root.engine.targetWpm
                onStep: dir => root.engine.targetWpm += dir * 5
            }
            Rectangle {
                width: parent.width
                height: 1
                color: Theme.outlineVariant
            }
            Stepper {
                title: "DAILY GOAL"
                unit: "min"
                value: root.engine.dailyGoal
                onStep: dir => root.engine.dailyGoal += dir * 5
            }
        }
    }
}
