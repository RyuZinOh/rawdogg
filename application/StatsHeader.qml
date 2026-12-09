import QtQuick
import rawdogg

Item {
    id: root

    required property TypingController engine

    implicitHeight: strip.implicitHeight

    KeyStrip {
        id: strip
        engine: root.engine
        width: parent.width
    }
}
