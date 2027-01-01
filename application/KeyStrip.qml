pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import rawdogg

Item {
    id: root
    required property TypingController engine
    property Chip picked: null
    implicitHeight: flow.implicitHeight

    function step(d: int) {
        const all = [];
        for (let i = 0; i < groups.count; ++i) {
            const g = groups.itemAt(i);
            if (!g || !g.shown)
                continue;
            for (let j = 0; j < g.chipRepeater.count; ++j)
                all.push(g.chipRepeater.itemAt(j));
        }
        if (all.length === 0)
            return;
        const i = all.indexOf(picked);
        if (i < 0)
            picked = all[Math.max(0, all.findIndex(c => c.focused))];
        else
            picked = all[(i + d + all.length) % all.length];
    }

    component Chip: Item {
        id: self
        required property string label
        required property bool locked
        required property bool passed
        required property bool focused
        required property int tries
        required property real acc
        required property real wpm
        property real targetWpm: 1
        property bool inspected: false
        readonly property real ratio: tries === 0 ? 0 : Math.min(1, wpm / Math.max(1, targetWpm))
        readonly property real strength: tries === 0 ? 0 : 0.12 + 0.88 * ratio
        property color fill: locked ? "transparent" : passed ? Theme.primary : Qt.tint(Theme.level2, Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, strength * 0.7))
        y: (48 - height) / 2
        width: focused ? 42 : 32
        height: Math.round(width * 1.12)
        scale: inspected ? 1.3 : 1
        z: inspected ? 1 : 0

        Behavior on width {
            NumberAnimation {
                duration: Theme.durMed
                easing.type: Easing.OutBack
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: Theme.durFast
                easing.type: Easing.OutBack
            }
        }
        Behavior on fill {
            ColorAnimation {
                duration: Theme.durMed
            }
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: self.inspected || self.focused ? 3 : 1
                strokeColor: self.inspected ? Theme.onSurfaceColor : self.focused ? Theme.primary : self.locked ? Qt.alpha(Theme.outlineVariant, 0.6) : Theme.outlineVariant
                fillColor: self.fill
                PathPolyline {
                    path: [Qt.point(self.width / 2, 0), Qt.point(self.width, self.height * 0.25), Qt.point(self.width, self.height * 0.75), Qt.point(self.width / 2, self.height), Qt.point(0, self.height * 0.75), Qt.point(0, self.height * 0.25), Qt.point(self.width / 2, 0)]
                }
            }
        }
        Text {
            anchors.centerIn: parent
            text: self.label
            color: self.locked ? Theme.outline : self.passed ? Theme.onPrimaryColor : Theme.onSurfaceColor
            opacity: self.locked ? 0.5 : 1
            font.pixelSize: Math.round(self.width * 0.52)
            font.weight: self.focused ? Font.Black : Font.Normal
        }
        Rectangle {
            visible: !self.locked && self.tries > 0 && self.acc < 0.9
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.bottom
            anchors.topMargin: 2
            width: 12
            height: 3
            color: Theme.error
        }
    }

    component Meter: Row {
        id: meter
        property string name
        property string value
        property real fill: 0
        property color tint: Theme.primary
        spacing: Theme.sp2

        Text {
            width: 48
            text: meter.name
            color: Theme.onSurfaceVariantColor
            font.pixelSize: Theme.ui(10)
            font.weight: Font.Black
            font.italic: true
        }
        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            Repeater {
                model: 10
                delegate: Rectangle {
                    id: seg
                    required property int index
                    width: 10
                    height: 9
                    color: index < Math.floor(meter.fill * 10) ? meter.tint : Theme.level4
                    transform: Shear {
                        xAngle: -18
                        origin.y: seg.height
                    }
                }
            }
        }
        Text {
            width: 52
            horizontalAlignment: Text.AlignRight
            text: meter.value
            color: Theme.onSurfaceColor
            font.pixelSize: Theme.ui(10)
        }
    }

    component FocusCard: Rectangle {
        id: card
        required property string label
        required property bool focused
        required property int tries
        required property real acc
        required property real wpm
        property real targetWpm: 1

        visible: focused
        width: body.width + Theme.sp4 * 2
        height: 80
        radius: Theme.radiusMd
        color: Theme.level2
        border.width: 1
        border.color: Theme.primary

        Row {
            id: body
            anchors.centerIn: parent
            spacing: Theme.sp4

            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: 44
                horizontalAlignment: Text.AlignHCenter
                text: card.label
                color: Theme.primary
                font.pixelSize: Theme.ui(30)
                font.weight: Font.Black
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                Meter {
                    name: "TRIES"
                    fill: Math.min(1, card.tries / 15)
                    value: Math.min(card.tries, 15) + "/15"
                }
                Meter {
                    name: "ACC"
                    fill: card.acc
                    value: card.tries > 0 ? Math.round(card.acc * 100) + "%" : "-"
                    tint: card.acc < 0.9 ? Theme.error : Theme.primary
                }
                Meter {
                    name: "WPM"
                    fill: Math.min(1, card.wpm / card.targetWpm)
                    value: Math.round(card.wpm) + "/" + Math.round(card.targetWpm)
                    tint: card.wpm < card.targetWpm ? Theme.tertiary : Theme.primary
                }
            }
        }
    }

    Flow {
        id: flow
        width: parent.width
        spacing: Theme.sp6

        Repeater {
            id: groups
            model: root.engine.strip
            delegate: Column {
                id: grp
                required property string stageName
                required property QtObject units
                required property bool shown
                required property bool hasFocus
                readonly property Repeater chipRepeater: chips
                visible: shown
                spacing: Theme.sp2

                Row {
                    spacing: Theme.sp3
                    Item {
                        width: title.implicitWidth + Theme.sp5
                        height: title.implicitHeight + 6
                        Rectangle {
                            id: tag
                            anchors.fill: parent
                            color: grp.hasFocus ? Theme.primary : Theme.level3
                            transform: Shear {
                                xAngle: -18
                                origin.y: tag.height
                            }
                        }
                        Text {
                            id: title
                            anchors.centerIn: parent
                            anchors.horizontalCenterOffset: 3
                            text: grp.stageName.toUpperCase()
                            color: grp.hasFocus ? Theme.onPrimaryColor : Theme.onSurfaceVariantColor
                            font.pixelSize: Theme.ui(11)
                            font.weight: Font.Black
                            font.italic: true
                        }
                    }
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        Repeater {
                            model: grp.units
                            delegate: Rectangle {
                                id: pip
                                required property bool passed
                                required property bool focused
                                width: 7
                                height: 8
                                color: passed ? Theme.primary : focused ? Theme.tertiary : Theme.level4
                                transform: Shear {
                                    xAngle: -18
                                    origin.y: pip.height
                                }
                            }
                        }
                    }
                }
                Row {
                    spacing: Theme.sp1
                    height: 48
                    Repeater {
                        id: chips
                        model: grp.units
                        delegate: Chip {
                            id: chip
                            targetWpm: root.engine.targetWpm
                            inspected: root.picked === chip
                        }
                    }
                }
            }
        }

        Repeater {
            model: root.engine.strip
            delegate: Row {
                id: cards
                required property QtObject units
                required property bool hasFocus
                visible: hasFocus && root.picked === null
                spacing: Theme.sp3

                Repeater {
                    model: cards.units
                    delegate: FocusCard {
                        targetWpm: root.engine.targetWpm
                    }
                }
            }
        }

        FocusCard {
            visible: root.picked !== null
            label: root.picked?.label ?? ""
            focused: root.picked?.focused ?? false
            tries: root.picked?.tries ?? 0
            acc: root.picked?.acc ?? 0
            wpm: root.picked?.wpm ?? 0
            targetWpm: root.engine.targetWpm
        }

        Text {
          text: "CTRL < >: letter stats | TAB: new words | ESC: back"
            color: Theme.onSurfaceVariantColor
            font.pixelSize: Theme.ui(11)
        }
    }
}
