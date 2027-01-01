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
    property string page: "menu"
    readonly property real pad: Theme.sp8
    readonly property int keyUnit: Math.floor(Math.max(20, Math.min(Theme.maxKeySize, (width - pad * 2) / 15)))

    function restoreFocus() {
        if (page === "freestyle")
            (freeLoader.item as Item).forceActiveFocus();
        else
            gameKeys.forceActiveFocus();
    }

    TypingController {
        id: ctl
        Component.onCompleted: start()
        onLayoutError: m => console.log("layout error:", m)
        onPhasesError: m => console.log("phases error:", m)
        onLessonFinished: win.showResult = true
    }

    Item {
        id: gameKeys
        anchors.fill: parent
        Keys.onPressed: e => {
            e.accepted = true;
            const ctrl = (e.modifiers & Qt.ControlModifier) !== 0;
            const arrow = e.key === Qt.Key_Left || e.key === Qt.Key_Right;
            if (wipe.running || (e.isAutoRepeat && !(ctrl && arrow)))
                return;
            if (e.key === Qt.Key_Escape) {
                if (strip.picked) {
                    strip.picked = null;
                    return;
                }
                win.down = ({});
                confirm.open();
                return;
            }
            const d = Object.assign({}, win.down);
            d[e.nativeScanCode - 8] = true;
            win.down = d;
            if (ctrl && arrow) {
                strip.step(e.key === Qt.Key_Left ? -1 : 1);
                return;
            }
            if (win.showResult) {
                if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Tab)
                    win.showResult = false;
                return;
            }
            if (e.key === Qt.Key_Backspace && ctrl) {
                strip.picked = null;
                ctl.eraseWord();
                return;
            }
            if (e.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
                return;
            if (e.key === Qt.Key_Control || e.key === Qt.Key_Shift)
                return;
            strip.picked = null;
            if (e.key === Qt.Key_Tab) {
                ctl.restart();
                return;
            }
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
        }
    }

    Item {
        anchors.fill: parent
        visible: win.page === "training"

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
            anchors.bottomMargin: Theme.sp5 + (win.showResult || !ctl.showKeyboard ? 0 : kb.height + Theme.sp4)
            sourceComponent: win.showResult ? resultPage : typingPage
        }

        KeyboardView {
            id: kb
            engine: ctl
            unit: win.keyUnit
            pressed: win.down
            visible: !win.showResult && ctl.showKeyboard
            homeX: (win.width - width) / 2
            homeY: win.height - Theme.sp5 - height
        }

        BackButton {
            readonly property bool shown: win.showResult || ctl.typed.length === 0

            x: win.pad
            y: win.height - height - Theme.sp5
            opacity: shown ? 1 : 0
            visible: opacity > 0.01
            enabled: shown

            Behavior on opacity {
                NumberAnimation {
                    duration: Theme.durMed
                }
            }
        }
    }

    MainMenu {
        id: menu
        anchors.fill: parent
        visible: win.page === "menu"
        locked: wipe.running
        Component.onCompleted: forceActiveFocus()
        onTraining: wipe.go("training")
        onFreestyle: wipe.go("freestyle")
        onStatistics: wipe.go("statistics")
        onSettings: wipe.go("settings")
        onQuit: exitDialog.open()
    }

    Loader {
        id: freeLoader
        anchors.fill: parent
        active: win.page === "freestyle"
        sourceComponent: FreestylePage {
            engine: ctl
            keyUnit: win.keyUnit
            locked: wipe.running
            onBack: confirm.open()
        }
        onLoaded: (item as Item).forceActiveFocus()
    }

    Loader {
        anchors.fill: parent
        active: win.page === "statistics"
        sourceComponent: StatsPage {
            engine: ctl
            onBack: wipe.go("menu")
        }
        onLoaded: (item as Item).forceActiveFocus()
    }

    Loader {
        anchors.fill: parent
        active: win.page === "settings"
        sourceComponent: SettingsPage {
            engine: ctl
            onBack: wipe.go("menu")
        }
        onLoaded: (item as Item).forceActiveFocus()
    }

    ConfirmDialog {
        id: confirm
        anchors.fill: parent
        z: 2000
        title: win.page === "freestyle" ? "LEAVE FREESTYLE?" : "LEAVE TRAINING?"
        onConfirmed: {
            win.restoreFocus();
            wipe.go("menu");
        }
        onCancelled: win.restoreFocus()
    }
    ExitDialog {
        id: exitDialog
        anchors.fill: parent
        z: 2500
        onConfirmed: Qt.quit()
        onCancelled: menu.forceActiveFocus()
    }
    SlashWipe {
        id: wipe

        property string target

        function go(name) {
            if (running)
                return;
            target = name;
            play();
        }

        anchors.fill: parent
        z: 3000
        onCovered: {
            if (win.page === "training") {
                ctl.restart();
                win.showResult = false;
                win.down = ({});
            }
            win.page = target;
            if (target === "training")
                gameKeys.forceActiveFocus();
            else if (target === "menu")
                menu.forceActiveFocus();
        }
    }
}
