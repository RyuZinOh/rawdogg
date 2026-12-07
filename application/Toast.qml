pragma ComponentBehavior: Bound
import QtQuick
import rawdogg

Rectangle {
    id: root

    required property TypingController engine

    readonly property int minTries: 15
    readonly property real minAcc: 0.90

    property bool shown: false
    property bool passed: true
    property var lines: []
    property string noteLine: ""
    property string verdict: ""
    property var snap: []
    property int autoHideMs: 0
    property real slide: shown ? 1 : 0

    readonly property var notesPass: ["You met every mandatory condition. Don't get cocky, I've watched you fumble.", "Clean and quick. I almost felt something. Almost.", "Both conditions cleared. Even a blind man gets lucky once in a while."]
    readonly property var verdictsPass: ["PASSED. Go on, take your next phase.", "PASSED. Fine, you've earned a little more of me.", "PASSED. Enjoy it, the next phase is going to hurt.", "PASSED. Not bad, now do it again when I'm not feeling generous."]

    readonly property var notesBoth: ["You failed both mandatory conditions. Slow and sloppy, a rare and sad combination.", "Neither fast nor accurate. You managed to disappoint in two directions at once.", "Both conditions missed. Impressive, in the way a car crash is impressive."]
    readonly property var verdictsBoth: ["FAILED THIS ONE!! Go beg the keyboard for forgiveness.", "FAILED THIS ONE!! Slow, sloppy and still here. Unbelievable.", "FAILED THIS ONE!! I've seen corpses with better rhythm.", "FAILED THIS ONE!! Get on your knees and drill it again."]

    readonly property var notesAcc: ["Speed was fine, accuracy wasn't. All that thrusting and zero precision. Embarrassing.", "You're fast but you miss the mark constantly. Premature, aren't you.", "Quick fingers, shaky aim. Hitting the wrong spot at full speed is not a skill."]
    readonly property var verdictsAcc: ["FAILED THIS ONE!! Slow down and learn where things go.", "FAILED THIS ONE!! Rushing in blind again, how predictable.", "FAILED THIS ONE!! Sloppy work, and you know it.", "FAILED THIS ONE!! Aim first, then come back and beg for another go."]

    readonly property var notesSpd: ["Accurate but slow. Cute. Foreplay is not a typing strategy.", "Every key correct, every key late. I've aged waiting on you.", "Careful and painfully slow. Do you treat everything this timidly?"]
    readonly property var verdictsSpd: ["FAILED THIS ONE!! Faster. I'm not here to watch you hesitate.", "FAILED THIS ONE!! Precision without pace is just a tease.", "FAILED THIS ONE!! Stop being gentle and get on with it.", "FAILED THIS ONE!! Speed up or get out."]

    readonly property var notesTries: ["Accurate and fast, yet you barely touched the keys. Commitment issues.", "Good numbers from a handful of presses proves nothing. Come back when you've put in the work.", "You quit after a couple of touches and called it a day. Lazy."]
    readonly property var verdictsTries: ["FAILED THIS ONE!! Don't stop halfway, finish what you start.", "FAILED THIS ONE!! Not enough effort, not enough me.", "FAILED THIS ONE!! One quick touch doesn't earn a pass.", "FAILED THIS ONE!! Put in the reps like you mean it."]

    function pick(arr) {
        return arr[Math.floor(Math.random() * arr.length)];
    }

    function show() {
        const target = Math.round(engine.targetWpm);
        const minAccPct = Math.round(minAcc * 100);

        passed = engine.lastPassed;

        const src = passed ? snap : engine.strip.filter(u => u.focus);
        const out = [];
        let allAcc = true;
        let allSpd = true;
        let allTries = true;

        for (const u of src) {
            const aOk = u.tries > 0 && u.acc >= minAcc;
            const sOk = u.wpm > 0 && u.wpm >= engine.targetWpm;
            const tOk = u.tries >= minTries;
            allAcc = allAcc && aOk;
            allSpd = allSpd && sOk;
            allTries = allTries && tOk;

            out.push({
                text: u.label + ":  you got accuracy " + Math.round(u.acc * 100) + "% out of minimum " + minAccPct + "%  (" + (aOk ? "ok" : "failed") + ")",
                ok: aOk
            });
            out.push({
                text: u.label + ":  you got " + Math.round(u.wpm) + " wpm out of minimum " + target + " wpm  (" + (sOk ? "ok" : "failed") + ")",
                ok: sOk
            });
            if (!tOk)
                out.push({
                    text: u.label + ":  you pressed it " + u.tries + " times out of minimum " + minTries + "  (failed)",
                    ok: false
                });
        }
        lines = out;

        if (passed) {
            noteLine = pick(notesPass);
            verdict = pick(verdictsPass);
        } else if (!allAcc && !allSpd) {
            noteLine = pick(notesBoth);
            verdict = pick(verdictsBoth);
        } else if (!allAcc) {
            noteLine = pick(notesAcc);
            verdict = pick(verdictsAcc);
        } else if (!allSpd) {
            noteLine = pick(notesSpd);
            verdict = pick(verdictsSpd);
        } else {
            noteLine = pick(notesTries);
            verdict = pick(verdictsTries);
        }

        shown = true;
        if (autoHideMs > 0)
            hideTimer.restart();
    }

    function dismiss() {
        hideTimer.stop();
        shown = false;
    }

    width: Math.min(parent.width - Theme.sp8 * 2, Math.max(380, body.implicitWidth + Theme.sp4 * 2))
    height: body.implicitHeight + Theme.sp4 * 2
    x: parent.width + Theme.sp4 - slide * (width + Theme.sp4 + Theme.sp5)
    y: Theme.sp5
    radius: Theme.radiusMd
    color: passed ? Theme.primaryContainer : Theme.errorContainer
    visible: shown || slide > 0.001
    z: 100

    Behavior on slide {
        Spring {
            spring: 3
            damping: 0.35
        }
    }

    Connections {
        target: root.engine

        function onProgressChanged() {
            if (root.engine.training)
                root.snap = root.engine.strip.filter(u => u.focus);
        }
    }

    Timer {
        id: hideTimer
        interval: root.autoHideMs
        onTriggered: root.shown = false
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: root.dismiss()
    }

    Column {
        id: body
        x: Theme.sp4
        y: Theme.sp4
        spacing: Theme.sp1

        Txt {
            role: "overline"
            text: "FROM RAWDOGG,"
            color: root.passed ? Theme.onPrimaryContainerColor : Theme.onErrorContainerColor
            font.bold: true
            font.italic: true
        }

        Repeater {
            model: root.lines

            delegate: Txt {
                required property var modelData

                role: "label"
                text: modelData.text
                color: root.passed ? Theme.onPrimaryContainerColor : Theme.onErrorContainerColor
                font.weight: Font.Normal
                opacity: modelData.ok ? 0.7 : 1
            }
        }

        Item {
            width: 1
            height: Theme.sp1
        }

        Txt {
            role: "label"
            text: root.noteLine
            color: root.passed ? Theme.onPrimaryContainerColor : Theme.onErrorContainerColor
            font.weight: Font.Normal
        }

        Txt {
            role: "label"
            text: root.verdict
            color: root.passed ? Theme.onPrimaryContainerColor : Theme.onErrorContainerColor
            font.weight: Font.Normal
        }
    }
}
