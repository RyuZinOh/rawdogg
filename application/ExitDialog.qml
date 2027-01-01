pragma ComponentBehavior: Bound
import QtQuick
import rawdogg

FocusScope {
    id: root
    property bool shown: false
    property int choice: 0
    property real enter: shown ? 1 : 0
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

    visible: enter > 0.01

    Behavior on enter {
        NumberAnimation {
            duration: Theme.durSlow
            easing.type: Easing.OutCubic
        }
    }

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
        color: Theme.level0
        opacity: 0.88 * root.enter
    }

    Item {
        anchors.centerIn: parent
        width: root.width * 1.2
        height: root.height * 0.5
        rotation: -6

        // thin echo lines above and below the band
        Rectangle {
            width: parent.width * root.enter
            height: 6
            y: -22
            color: Theme.primary
        }
        Rectangle {
            anchors.right: parent.right
            width: parent.width * root.enter
            height: 6
            y: parent.height + 16
            color: Theme.primary
        }

        Rectangle {
            id: band
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: parent.height * root.enter
            color: Theme.primary
            clip: true

            Item {
                id: content
                readonly property real textX: root.width * 0.22
                width: band.width
                height: root.height * 0.5
                anchors.verticalCenter: parent.verticalCenter
                opacity: root.enter

                Emblem {
                    width: content.height * 1.35
                    height: width
                    x: content.width - root.width * 0.1 - width * 0.82
                    y: content.height - height * 0.68
                    rotation: 6
                    shape: root.choice
                }

                Column {
                    x: content.textX - (1 - root.enter) * 80
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Theme.sp5

                    Text {
                        text: "विदा?"
                        color: Theme.onPrimaryColor
                        renderType: Text.QtRendering
                        font.pixelSize: content.height * 0.34
                        font.weight: Font.Black
                    }

                    Text {
                        text: root.choice === 0 ? "one more round?" : "फेरि भेटौँला | see you again"
                        color: Theme.onPrimaryColor
                        opacity: 0.75
                        font.pixelSize: Theme.ui(16)
                        font.italic: true
                        font.letterSpacing: 2
                    }

                    Item {
                        id: options
                        readonly property real optionWidth: 150
                        readonly property real gap: Theme.sp8
                        width: optionWidth * 2 + gap
                        height: 56

                        Rectangle {
                            id: plate
                            x: root.choice * (options.optionWidth + options.gap)
                            width: options.optionWidth
                            height: options.height
                            color: Theme.onPrimaryColor
                            transform: Shear {
                                xAngle: -16
                                origin.y: plate.height / 2
                            }
                            Behavior on x {
                                enabled: root.shown
                                NumberAnimation {
                                    duration: Theme.durSlow
                                    easing.type: Easing.OutCubic
                                }
                            }
                        }

                        Repeater {
                            model: ["STAY", "EXIT"]
                            delegate: Text {
                                required property string modelData
                                required property int index
                                x: index * (options.optionWidth + options.gap)
                                width: options.optionWidth
                                height: options.height
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                text: modelData
                                color: root.choice === index ? Theme.primary : Theme.onPrimaryColor
                                renderType: Text.QtRendering
                                font.pixelSize: Theme.ui(22)
                                font.weight: Font.Black
                                font.italic: true
                                font.letterSpacing: 3
                                Behavior on color {
                                    ColorAnimation {
                                        duration: Theme.durMed
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
