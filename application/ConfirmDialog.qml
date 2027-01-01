pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import rawdogg

FocusScope {
    id: root

    property bool shown: false
    property string title
    property int choice: 0

    signal confirmed
    signal cancelled

    function open() {
        choice = 0;
        shown = true;
        forceActiveFocus();
    }

    function pick(i) {
        if (!shown)
            return;
        shown = false;
        if (i === 1)
            confirmed();
        else
            cancelled();
    }

    visible: shown

    Keys.onPressed: e => {
        e.accepted = true;
        if (e.isAutoRepeat)
            return;
        if (e.key === Qt.Key_Escape)
            pick(0);
        else if (e.key === Qt.Key_Left || e.key === Qt.Key_H)
            choice = 0;
        else if (e.key === Qt.Key_Right || e.key === Qt.Key_L)
            choice = 1;
        else if (e.key === Qt.Key_Tab)
            choice = 1 - choice;
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter)
            pick(choice);
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(Theme.level0, 0.85)
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
    }

    Item {
        id: panel
        anchors.centerIn: parent
        width: 460
        height: 220

        Shape {
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeWidth: -1
                fillColor: Theme.primaryContainer
                PathPolyline {
                    path: [Qt.point(-18, 26), Qt.point(476, -14), Qt.point(444, 236), Qt.point(16, 212), Qt.point(-18, 26)]
                }
            }

            ShapePath {
                strokeWidth: 2
                strokeColor: Theme.primary
                fillColor: Theme.level1
                PathPolyline {
                    path: [Qt.point(20, 0), Qt.point(460, 8), Qt.point(436, 220), Qt.point(0, 204), Qt.point(20, 0)]
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 44
            rotation: -3
            text: root.title
            color: Theme.onSurfaceColor
            font.pixelSize: Theme.ui(26)
            font.weight: Font.Black
            font.italic: true
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 38
            spacing: Theme.sp8

            Repeater {
                model: ["STAY", "LEAVE"]
                delegate: Item {
                    id: option

                    required property string modelData
                    required property int index
                    readonly property bool on: root.choice === index

                    width: 150
                    height: 52
                    scale: on ? 1.08 : 1

                    Behavior on scale {
                        NumberAnimation {
                            duration: Theme.durMed
                            easing.type: Easing.OutBack
                        }
                    }

                    Rectangle {
                        id: plate
                        anchors.fill: parent
                        color: option.on ? Theme.primary : Theme.level4
                        transform: Shear {
                            xAngle: -14
                            origin.y: plate.height / 2
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: option.modelData
                        color: option.on ? Theme.onPrimaryColor : Theme.onSurfaceColor
                        font.pixelSize: Theme.ui(18)
                        font.weight: Font.Black
                        font.italic: true
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: root.choice = option.index
                        onClicked: root.pick(option.index)
                    }
                }
            }
        }
    }
}
