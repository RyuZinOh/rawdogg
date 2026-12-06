import QtQuick
import rawdogg

Text {
    font.family: Theme.uiFamily
    id: root
    signal clicked

    color: area.containsMouse ? Theme.currentText : Theme.statusText
    font.pixelSize: 18 * Theme.uiScale
    MouseArea {
        id: area
        anchors.fill: parent
        anchors.margins: -8
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
