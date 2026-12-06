import QtQuick
import rawdogg

Window {
    width: 900
    height: 400
    visible: true
    color: "#111111"
    title: "rawdogg"

    TypingController {
        id: engine
        target: "सा सु से सो"
        Component.onCompleted: setLayout("np")
        onLayoutError: m => console.log("layout error:", m)
    }

    Item {
        anchors.fill: parent
        focus: true
        Keys.onPressed: e => {
            e.accepted = true;
            if (e.key === Qt.Key_Escape) {
                engine.restart();
                return;
            }
            if (e.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
                return;
            engine.keyPressed(e.nativeScanCode, (e.modifiers & Qt.ShiftModifier) !== 0);
        }
    }

    Column {
        anchors.centerIn: parent
        spacing: 20

        Text {
            text: engine.target
            color: "#666"
            font.pixelSize: 48
            font.family: "Noto Sans Devanagari"
        }

        Text {
            text: engine.typed
            color: "#6c6"
            font.pixelSize: 48
            font.family: "Noto Sans Devanagari"
        }

        Text {
            color: engine.typable ? "#999" : "#c66"
            font.pixelSize: 18
            text: !engine.typable ? "not typable on this layout: " + engine.unreachable : engine.finished ? "done, errors: " + engine.errors : "next evdev: " + engine.nextKey + "  shift: " + engine.nextShift + "  errors: " + engine.errors
        }
    }
}
