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

    property var down: ({})

    readonly property real pad: 32
    readonly property int fontSize: Math.round(Math.max(36, Math.min(60, height / 12)))
    readonly property real keyScale: 1
    readonly property real barHeight: 60
    readonly property int u: Math.floor(Math.max(20, Math.min(Theme.maxKeySize, (width - 2 * pad) / 15, (height - 560 - barHeight) / 5)) * keyScale)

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
            const d = Object.assign({}, win.down);
            d[e.nativeScanCode - 8] = true;
            win.down = d;
            if (e.key === Qt.Key_Escape) {
                ctl.restart();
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

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: win.pad
        anchors.rightMargin: win.pad
        anchors.topMargin: 24
        anchors.bottomMargin: 20 + win.barHeight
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

            Text {
                anchors.top: parent.top
                anchors.left: parent.left
                visible: ctl.training
                text: ctl.gateSummary
                color: Theme.onSurfaceVariantColor
                font.family: Theme.fontFamily
                font.pixelSize: Theme.ui(14)
                lineHeight: 1.3
            }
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
                    pressed: win.down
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
    BottomBar {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: win.barHeight
    }
}
