pragma ComponentBehavior: Bound
import QtQuick
import rawdogg

Window {
    id: win
    width: 1920
    height: 1080
    visible: true
    color: Theme.level0
    title: "rawdogg"

    property var down: ({})
    property bool showResult: false
    readonly property real pad: Theme.sp8
    readonly property real barHeight: 60
    readonly property int keyUnit: Math.floor(Math.max(20, Math.min(Theme.maxKeySize, (width - pad * 2) / 15)))

    TypingController {
        id: ctl
        Component.onCompleted: start()
        onLayoutError: m => console.log("layout error:", m)
        onPhasesError: m => console.log("phases error:", m)
        onLessonFinished: win.showResult = true
    }

    Item {
        anchors.fill: parent
        focus: true

        Keys.onPressed: e => {
            e.accepted = true;
            if (e.isAutoRepeat)
                return;
            const d = Object.assign({}, win.down);
            d[e.nativeScanCode - 8] = true;
            win.down = d;
            if (win.showResult) {
                if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Escape || e.key === Qt.Key_Tab)
                    win.showResult = false;
                return;
            }
            if (e.key === Qt.Key_Escape) {
                ctl.restart();
                return;
            }
            if (e.key === Qt.Key_Backspace && (e.modifiers & Qt.ControlModifier)) {
                ctl.eraseWord();
                return;
            }
            if (e.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
                return;
            ctl.keyPressed(e.nativeScanCode, (e.modifiers & Qt.ShiftModifier) !== 0);
        }

        Keys.onReleased: e => {
            e.accepted = true;
            if (e.isAutoRepeat)
                return;
            const d = Object.assign({}, win.down);
            delete d[e.nativeScanCode - 8];
            win.down = d;
        }
    }

    Component {
        id: typingPage

        TypingPage {
            engine: ctl
        }
    }

    Component {
        id: resultPage

        ResultPage {
            engine: ctl
            onNext: win.showResult = false
        }
    }

    KeyStrip {
        id: strip
        engine: ctl
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: win.pad
        anchors.rightMargin: win.pad
        anchors.topMargin: Theme.sp6
    }

    Loader {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: strip.bottom
        anchors.bottom: parent.bottom
        anchors.leftMargin: win.pad
        anchors.rightMargin: win.pad
        anchors.topMargin: Theme.sp5
        anchors.bottomMargin: Theme.sp5 + win.barHeight + (win.showResult ? 0 : kb.height + Theme.sp4)
        sourceComponent: win.showResult ? resultPage : typingPage
    }

    KeyboardView {
        id: kb
        engine: ctl
        unit: win.keyUnit
        pressed: win.down
        visible: !win.showResult
        homeX: (win.width - width) / 2
        homeY: win.height - win.barHeight - Theme.sp5 - height
    }

    Bar {
        engine: ctl
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: win.barHeight
    }
}
