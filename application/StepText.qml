import QtQuick
import rawdogg

Txt {
    id: root

    signal clicked

    role: "title"
    color: area.containsMouse ? Theme.onSurfaceColor : Theme.onSurfaceVariantColor

    MouseArea {
        id: area
        anchors.fill: parent
        anchors.margins: -Theme.sp2
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
