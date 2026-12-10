pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import rawdogg

Window {
    id: win
    width: 1100
    height: 900
    minimumWidth: 800
    minimumHeight: 700
    visible: true
    color: Theme.level0
    title: "rawdogg"

    property var down: ({})
    property bool showResult: false
    readonly property real pad: Theme.sp8
    readonly property int fontSize: Math.round(Math.max(36, Math.min(60, height / 12)))
    readonly property real keyScale: 1
    readonly property real barHeight: 60
    readonly property int u: Math.floor(Math.max(20, Math.min(Theme.maxKeySize, (width - 2 * pad) / 15, (height - 690 - barHeight) / 5)) * keyScale)

    TypingController {
        id: ctl
        Component.onCompleted: start()
        onLayoutError: m => console.log("layout error:", m)
        onPhasesError: m => console.log("phases error:", m)
        onLessonFinished: win.showResult = true
    }

    Item {
        id: input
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

        Item {
            ColumnLayout {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.sp8

                TypingCard {
                    engine: ctl
                    fontSize: win.fontSize
                    Layout.fillWidth: true
                }

                Rectangle {
                    id: board
                    readonly property real pad: Theme.sp4
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: kb.implicitWidth - 4 + pad * 2
                    implicitHeight: kb.implicitHeight - 4 + pad * 2
                    radius: Theme.radiusLg
                    color: Theme.surfaceContainerLowest
                    border.width: 1
                    border.color: Theme.outlineVariant

                    KeyboardView {
                        id: kb
                        engine: ctl
                        unit: win.u
                        pressed: win.down
                        x: board.pad
                        y: board.pad
                    }
                }
            }
        }
    }

    Component {
        id: resultPage

        ResultView {
            engine: ctl
            onNext: win.showResult = false
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: win.pad
        anchors.rightMargin: win.pad
        anchors.topMargin: Theme.sp6
        anchors.bottomMargin: Theme.sp5 + win.barHeight
        spacing: Theme.sp5

        StatsHeader {
            engine: ctl
            Layout.fillWidth: true
        }

        Loader {
            Layout.fillWidth: true
            Layout.fillHeight: true
            sourceComponent: win.showResult ? resultPage : typingPage
        }
    }

    BottomBar {
        engine: ctl
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: win.barHeight
    }
}
