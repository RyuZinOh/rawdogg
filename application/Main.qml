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

    readonly property real pad: 32
    readonly property real fontSize: Math.max(36, Math.min(60, height / 12))
    readonly property real keyScale: 1
    readonly property real u: Math.max(20, Math.min(Theme.maxKeySize, (width - 2 * pad) / 15, (height - 560) / 5) * keyScale)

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

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: win.pad
        anchors.rightMargin: win.pad
        anchors.topMargin: 24
        anchors.bottomMargin: 20
        spacing: 20

        StatsHeader {
            engine: ctl
            Layout.fillWidth: true
            onLayoutClicked: picker.open()
        }

        KeyStrip {
            engine: ctl
            visible: ctl.training
            Layout.fillWidth: true
        }

        DailyGoal {
            engine: ctl
            Layout.fillWidth: true
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ColumnLayout {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 40

                TypingCard {
                    engine: ctl
                    fontSize: win.fontSize
                    Layout.fillWidth: true
                    Layout.preferredHeight: win.fontSize * 3.2
                }

                KeyboardView {
                    engine: ctl
                    unit: win.u
                    Layout.alignment: Qt.AlignHCenter
                }
            }
        }

        ControlsBar {
            engine: ctl
            visible: ctl.training
            Layout.fillWidth: true
        }
    }

    LayoutPicker {
        id: picker
        engine: ctl
        onClosed: input.forceActiveFocus()
    }
}
