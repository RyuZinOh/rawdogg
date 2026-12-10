import QtQuick
import rawdogg

Rectangle {
    id: root
    property string glyph
    signal clicked

    width: 34
    height: 34
    radius: Theme.radiusSm
    color: area.pressed ? Theme.primary : Qt.tint(Theme.level4, Qt.rgba(Theme.onSurfaceColor.r, Theme.onSurfaceColor.g, Theme.onSurfaceColor.b, area.containsMouse ? Theme.stateHover : 0))
    border.width: 1
    border.color: Theme.outlineVariant

    Behavior on color {
        ColorAnimation {
            duration: Theme.durFast
        }
    }

    Text {
        anchors.centerIn: parent
        text: root.glyph
        color: area.pressed ? Theme.onPrimaryColor : Theme.onSurfaceColor
        font.pixelSize: Theme.ui(19)
        font.weight: Font.Medium
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: {
            root.clicked();
            holdTimer.restart();
        }
        onReleased: {
            holdTimer.stop();
            repeatTimer.stop();
        }
        onCanceled: {
            holdTimer.stop();
            repeatTimer.stop();
        }
    }

    Timer {
        id: holdTimer
        interval: 380
        onTriggered: repeatTimer.start()
    }
    Timer {
        id: repeatTimer
        interval: 80
        repeat: true
        onTriggered: root.clicked()
    }
}
