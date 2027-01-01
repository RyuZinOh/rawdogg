pragma ComponentBehavior: Bound
import QtQuick
import rawdogg

FocusScope {
    id: root

    required property TypingController engine
    property int row: 0
    readonly property real today: Math.min(1, engine.dailyMinutes / Math.max(1, engine.dailyGoal))

    signal back

    function setSpeed(v) {
        engine.targetWpm = Math.max(5, Math.min(150, v));
    }

    function setGoal(v) {
        engine.dailyGoal = Math.max(5, Math.min(120, v));
    }

    function nudge(d) {
        if (row === 0)
            setSpeed(Math.round(engine.targetWpm) + d * 5);
        else if (row === 1)
            setGoal(Math.round(engine.dailyGoal) + d * 5);
        else
            engine.showKeyboard = d > 0;
    }

    Keys.onPressed: e => {
        e.accepted = true;
        if (e.key === Qt.Key_Escape || e.key === Qt.Key_Backspace)
            back();
        else if (e.key === Qt.Key_Up || e.key === Qt.Key_K)
            row = Math.max(0, row - 1);
        else if (e.key === Qt.Key_Down || e.key === Qt.Key_J)
            row = Math.min(2, row + 1);
        else if (e.key === Qt.Key_Left || e.key === Qt.Key_H)
            nudge(-1);
        else if (e.key === Qt.Key_Right || e.key === Qt.Key_L)
            nudge(1);
        else if (row === 2 && (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space))
            engine.showKeyboard = !engine.showKeyboard;
    }

    component Dial: Rectangle {
        id: dial

        property string title
        property string unit
        property int value
        property int maxValue
        property var ranks: []
        property bool selected: false
        readonly property int count: maxValue / 5
        readonly property string rank: {
            let name = "";
            for (const r of ranks)
                if (value >= r.at)
                    name = r.name;
            return name;
        }

        signal picked(int v)
        signal entered

        height: 190
        radius: Theme.radiusLg
        color: selected ? Theme.level2 : Theme.level1
        border.width: selected ? 2 : 1
        border.color: selected ? Theme.primary : Theme.outlineVariant
        scale: selected ? 1.02 : 1

        onRankChanged: pop.restart()

        Behavior on scale {
            NumberAnimation {
                duration: Theme.durMed
                easing.type: Easing.OutBack
            }
        }

        HoverHandler {
            onHoveredChanged: if (hovered)
                dial.entered()
        }

        Text {
            x: Theme.sp6
            y: Theme.sp5
            text: dial.title
            color: Theme.onSurfaceVariantColor
            font.pixelSize: Theme.ui(12)
            font.letterSpacing: 2
        }

        Text {
            id: rankText
            x: Theme.sp6
            y: Theme.sp10
            text: dial.rank
            color: Theme.primary
            transformOrigin: Item.Left
            font.pixelSize: Theme.ui(28)
            font.weight: Font.Black
            font.italic: true

            NumberAnimation {
                id: pop
                target: rankText
                property: "scale"
                from: 1.3
                to: 1
                duration: Theme.durSlow
                easing.type: Easing.OutBack
            }
        }

        Text {
            anchors.right: parent.right
            anchors.rightMargin: Theme.sp6
            y: Theme.sp5
            text: dial.value + " " + dial.unit
            color: Theme.onSurfaceColor
            font.pixelSize: Theme.ui(32)
            font.weight: Font.Black
        }

        Item {
            id: bars
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: Theme.sp6
            height: 60

            Repeater {
                model: dial.count
                delegate: Rectangle {
                    id: bar
                    required property int index
                    readonly property bool lit: (index + 1) * 5 <= dial.value

                    x: index * bars.width / dial.count
                    width: bars.width / dial.count - 4
                    height: 18 + 42 * index / (dial.count - 1)
                    y: bars.height - height
                    color: lit ? Theme.primary : Theme.level4
                    transform: Shear {
                        xAngle: -12
                        origin.y: bar.height
                    }

                    Behavior on color {
                        ColorAnimation {
                            duration: Theme.durMed
                        }
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                function pick(px) {
                    const i = Math.ceil(px / width * dial.count);
                    dial.picked(Math.max(1, Math.min(dial.count, i)) * 5);
                }
                onPressed: e => pick(e.x)
                onPositionChanged: e => pick(e.x)
            }
        }
    }

    Text {
        x: root.width * 0.08
        y: root.height * 0.08
        text: "Loadout"
        color: Theme.primary
        font.pixelSize: Theme.ui(32)
        font.weight: Font.Black
        font.italic: true
    }

    Column {
        anchors.centerIn: parent
        width: Math.min(760, root.width * 0.84)
        spacing: Theme.sp6

        Dial {
            width: parent.width
            title: "TARGET SPEED"
            unit: "wpm"
            value: Math.round(root.engine.targetWpm)
            maxValue: 150
            selected: root.row === 0
            ranks: [
                {
                    at: 0,
                    name: "Rookie"
                },
                {
                    at: 20,
                    name: "Apprentice"
                },
                {
                    at: 35,
                    name: "Adept"
                },
                {
                    at: 50,
                    name: "Expert"
                },
                {
                    at: 70,
                    name: "Master"
                },
                {
                    at: 100,
                    name: "Legend"
                }
            ]
            onEntered: root.row = 0
            onPicked: v => root.setSpeed(v)
        }

        Dial {
            width: parent.width
            title: "DAILY GOAL"
            unit: "min"
            value: Math.round(root.engine.dailyGoal)
            maxValue: 120
            selected: root.row === 1
            ranks: [
                {
                    at: 0,
                    name: "Chill"
                },
                {
                    at: 15,
                    name: "Steady"
                },
                {
                    at: 30,
                    name: "Focused"
                },
                {
                    at: 45,
                    name: "Grinder"
                },
                {
                    at: 75,
                    name: "Obsessed"
                }
            ]
            onEntered: root.row = 1
            onPicked: v => root.setGoal(v)
        }
        Rectangle {
            width: parent.width
            height: 72
            radius: Theme.radiusLg
            color: root.row === 2 ? Theme.level2 : Theme.level1
            border.width: root.row === 2 ? 2 : 1
            border.color: root.row === 2 ? Theme.primary : Theme.outlineVariant

            Text {
                x: Theme.sp6
                anchors.verticalCenter: parent.verticalCenter
                text: "KEYBOARD"
                color: Theme.onSurfaceVariantColor
                font.pixelSize: Theme.ui(12)
                font.letterSpacing: 2
            }

            Rectangle {
                id: toggle
                anchors.right: parent.right
                anchors.rightMargin: Theme.sp6
                anchors.verticalCenter: parent.verticalCenter
                width: 100
                height: 36
                color: root.engine.showKeyboard ? Theme.primary : Theme.level4
                transform: Shear {
                    xAngle: -14
                    origin.y: toggle.height
                }

                Text {
                    anchors.centerIn: parent
                    text: root.engine.showKeyboard ? "ON" : "OFF"
                    color: root.engine.showKeyboard ? Theme.onPrimaryColor : Theme.onSurfaceVariantColor
                    font.pixelSize: Theme.ui(16)
                    font.weight: Font.Black
                    font.italic: true
                }
            }

            HoverHandler {
                onHoveredChanged: if (hovered)
                    root.row = 2
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.engine.showKeyboard = !root.engine.showKeyboard
            }
        }

        Column {
            width: parent.width
            spacing: Theme.sp2

            Text {
                text: root.today >= 1 ? "Quest complete" : "Today's quest  " + Math.floor(root.engine.dailyMinutes) + " / " + Math.round(root.engine.dailyGoal) + " min"
                color: root.today >= 1 ? Theme.primary : Theme.onSurfaceVariantColor
                font.pixelSize: Theme.ui(14)
            }

            Rectangle {
                width: parent.width
                height: 8
                radius: 4
                color: Theme.level3

                Rectangle {
                    width: parent.width * root.today
                    height: parent.height
                    radius: parent.radius
                    color: Theme.primary

                    Behavior on width {
                        NumberAnimation {
                            duration: Theme.durSlow
                            easing.type: Easing.OutCubic
                        }
                    }
                }
            }
        }
    }
    BackButton {
        x: root.width * 0.08
        y: root.height * 0.86
        onClicked: root.back()
    }
}
