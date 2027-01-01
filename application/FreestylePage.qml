pragma ComponentBehavior: Bound
import QtQuick
import rawdogg

FocusScope {
    id: root

    required property TypingController engine
    property bool locked: false
    property int keyUnit: 40
    property string text: ""
    property var down: ({})

    signal back

    function leave() {
        down = ({});
        back();
    }

    Keys.onPressed: e => {
        e.accepted = true;
        if (locked)
            return;
        if (e.key === Qt.Key_Escape) {
            if (!e.isAutoRepeat)
                leave();
            return;
        }
        const d = Object.assign({}, down);
        d[e.nativeScanCode - 8] = true;
        down = d;
        if (e.key === Qt.Key_Backspace) {
            if (e.modifiers & Qt.ControlModifier)
                text = text.replace(/(\S+\s*|\s+)$/, "");
            else
                text = text.slice(0, -1);
            return;
        }
        if (e.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
            return;
        if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter)
            text += "\n";
        else
            text += engine.charFor(e.nativeScanCode, (e.modifiers & Qt.ShiftModifier) !== 0);
    }

    Keys.onReleased: e => {
        e.accepted = true;
        if (e.isAutoRepeat)
            return;
        const d = Object.assign({}, down);
        delete d[e.nativeScanCode - 8];
        down = d;
    }

    Item {
        id: canvas
        anchors.top: parent.top
        anchors.topMargin: Theme.sp10
        anchors.bottom: parent.bottom
        anchors.bottomMargin: kb.visible ? kb.height + Theme.sp10 : 100
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(1100, parent.width * 0.8)
        clip: true

        TextEdit {
            id: edit
            width: canvas.width
            y: Math.min((canvas.height - root.keyUnit) / 2, canvas.height - height)
            text: root.text
            readOnly: true
            enabled: false
            wrapMode: TextEdit.Wrap
            color: Theme.onSurfaceColor
            font.pixelSize: Theme.ui(32)
            onTextChanged: cursorPosition = length
        }

        Rectangle {
            x: edit.cursorRectangle.x
            y: edit.y + edit.cursorRectangle.y
            width: 3
            height: edit.cursorRectangle.height
            color: Theme.primary
        }

        Text {
            x: Theme.sp3
            y: edit.y
            visible: root.text.length === 0
            text: "type anything..."
            color: Theme.outline
            font.pixelSize: Theme.ui(32)
            font.italic: true
        }
    }

    KeyboardView {
        id: kb
        engine: root.engine
        free: true
        unit: root.keyUnit
        pressed: root.down
        visible: root.engine.showKeyboard
        homeX: (root.width - width) / 2
        homeY: root.height - Theme.sp5 - height
    }

    BackButton {
        x: Theme.sp8
        y: root.height - height - Theme.sp5
        visible: root.text.length === 0
        onClicked: root.leave()
    }
}
