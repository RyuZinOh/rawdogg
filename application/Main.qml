pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import rawdogg

Window {
    id: win
    width: 1100
    height: 760
    minimumWidth: 800
    minimumHeight: 620
    visible: true
    color: Theme.background
    title: "rawdogg"

    readonly property real pad: 48
    readonly property real u: Math.max(24, Math.min(56, (width - 2 * pad) / 15, (height - 480) / 5))

    TypingController {
        id: ctl
        target: "सा सु से सो"
        Component.onCompleted: restoreLayout()
        onLayoutError: m => console.log("layout error:", m)
        onPhasesError: m => console.log("phases error:", m)
    }

    Item {
        id: input
        anchors.fill: parent
        focus: true
        Keys.onPressed: e => {
            e.accepted = true;
            if (e.isAutoRepeat)
                return;
            if (e.key === Qt.Key_Escape) {
                ctl.restart();
                return;
            }
            if (e.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
                return;
            ctl.keyPressed(e.nativeScanCode, (e.modifiers & Qt.ShiftModifier) !== 0);
        }
    }

    Rectangle {
        anchors.top: parent.top
        anchors.left: parent.left
        width: parent.width * Math.min(1, ctl.dailyMinutes / Math.max(1, ctl.dailyGoal))
        height: 3
        color: Theme.typedText
    }

    StatsHeader {
        id: header
        engine: ctl
        onLayoutClicked: picker.open()
        anchors.top: parent.top
        anchors.topMargin: 28
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: win.pad
        anchors.rightMargin: win.pad
    }
    LayoutPicker {
        id: picker
        engine: ctl
        onClosed: input.forceActiveFocus()
    }

    KeyStrip {
        id: strip
        engine: ctl
        visible: ctl.training
        anchors.top: header.bottom
        anchors.topMargin: 20
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: win.pad
        anchors.rightMargin: win.pad
    }

    ControlsBar {
        id: controls
        engine: ctl
        visible: ctl.training
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 20
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: win.pad
        anchors.rightMargin: win.pad
    }

    Item {
        id: stage
        anchors.top: strip.visible ? strip.bottom : header.bottom
        anchors.topMargin: 20
        anchors.bottom: controls.visible ? controls.top : parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: win.pad
        anchors.rightMargin: win.pad

        ColumnLayout {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 40

            TypingCard {
                engine: ctl
                fontSize: Math.max(30, Math.min(52, win.height / 13))
                Layout.fillWidth: true
            }

            KeyboardView {
                engine: ctl
                unit: win.u
                Layout.alignment: Qt.AlignHCenter
            }
        }
    }
}
