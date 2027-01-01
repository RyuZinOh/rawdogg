pragma ComponentBehavior: Bound
import QtQuick
import rawdogg

FocusScope {
    id: root

    required property TypingController engine
    readonly property int weeks: Math.max(1, Math.ceil(engine.activity.length / 7))

    signal back

    Keys.onPressed: e => {
        e.accepted = true;
        if (e.key === Qt.Key_Escape || e.key === Qt.Key_Backspace)
            root.back();
    }

    Text {
        x: root.width * 0.08
        y: root.height * 0.08
        text: "Statistics"
        color: Theme.primary
        font.pixelSize: Theme.ui(32)
        font.weight: Font.Black
        font.italic: true
    }

    ActivityGrid {
        anchors.centerIn: parent
        cells: root.engine.activity
        cell: Math.max(6, Math.min(24, root.width * 0.8 / root.weeks - gap))
        total: root.engine.activityTotal
        activeDays: root.engine.activeDays
        bestStreak: root.engine.bestStreak
        streak: root.engine.streak
    }

    BackButton {
        x: root.width * 0.08
        y: root.height * 0.86
        onClicked: root.back()
    }
}
