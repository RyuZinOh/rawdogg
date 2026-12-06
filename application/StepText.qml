import QtQuick
import rawdogg

Text {
    font.family: Theme.uiFamily
    id: root
    signal clicked

    color: area.containsMouse ? Theme.onSurfaceColor : Theme.onSurfaceVariantColor
    font.pixelSize: Theme.ui(18)
    MouseArea {
        id: area
        anchors.fill: parent
        anchors.margins: -8
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
