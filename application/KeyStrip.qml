pragma ComponentBehavior: Bound
import QtQuick
import rawdogg

Item {
    id: root

    required property TypingController engine

    readonly property var groups: {
        const out = [];
        const s = engine.strip;
        for (let i = 0; i < s.length; ++i) {
            if (out.length === 0 || out[out.length - 1].stage !== s[i].stage)
                out.push({
                    stage: s[i].stage,
                    name: s[i].stageName,
                    items: []
                });
            out[out.length - 1].items.push(s[i]);
        }
        return out.filter(g => g.items.some(u => !u.locked));
    }

    property Item tipChip: null
    property var tipInfo: null
    property bool tipShown: false

    implicitHeight: flow.implicitHeight

    function showTip(chip) {
        hideTimer.stop();
        tipInfo = {
            label: chip.modelData.label,
            locked: chip.locked,
            passed: chip.passed,
            focused: chip.focused,
            tries: chip.modelData.tries,
            acc: chip.modelData.acc,
            wpm: chip.modelData.wpm
        };
        tipChip = chip;
        tipShown = true;
    }

    function hideTip(chip) {
        if (tipChip === chip)
            hideTimer.restart();
    }

    onVisibleChanged: if (!visible) {
        hideTimer.stop();
        tipShown = false;
    }

    Timer {
        id: hideTimer
        interval: 150
        onTriggered: root.tipShown = false
    }

    Flow {
        id: flow
        width: parent.width
        spacing: Theme.sp8

        Repeater {
            model: root.groups

            delegate: Column {
                id: grp

                required property var modelData
                readonly property bool hasFocus: modelData.items.some(u => u.focus)

                spacing: Theme.sp2

                Txt {
                    role: "overline"
                    text: grp.hasFocus && root.engine.phaseLabel !== "" ? root.engine.phaseLabel.toUpperCase() : grp.modelData.name.toUpperCase()
                    color: grp.hasFocus ? Theme.onSurfaceColor : Theme.onSurfaceVariantColor
                    font.pixelSize: Theme.ui(11)
                }

                Row {
                    id: chips
                    spacing: Theme.sp1
                    height: 36

                    Repeater {
                        model: grp.modelData.items

                        delegate: Rectangle {
                            id: chip

                            required property var modelData
                            readonly property real ratio: modelData.tries === 0 ? 0 : Math.min(1, modelData.wpm / Math.max(1, root.engine.targetWpm))
                            readonly property real strength: modelData.tries === 0 ? 0 : 0.12 + 0.88 * ratio
                            readonly property bool passed: modelData.passed
                            readonly property bool locked: modelData.locked
                            readonly property bool focused: modelData.focus
                            readonly property bool hovered: chipHover.hovered

                            y: (36 - height) / 2
                            width: focused ? 36 : 28
                            height: width
                            radius: Theme.radiusSm
                            color: locked ? "transparent" : passed ? Theme.primaryContainer : Qt.tint(Theme.level2, Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, strength))
                            border.width: focused ? 2 : 1
                            border.color: focused ? Theme.primary : locked ? Qt.alpha(Theme.outlineVariant, 0.5) : Theme.outlineVariant

                            onHoveredChanged: hovered ? root.showTip(chip) : root.hideTip(chip)
                            onModelDataChanged: if (hovered)
                                root.showTip(chip)
                            Component.onDestruction: root.hideTip(chip)

                            Behavior on width {
                                NumberAnimation {
                                    duration: Theme.durMed
                                    easing.type: Easing.OutCubic
                                }
                            }

                            Behavior on color {
                                ColorAnimation {
                                    duration: Theme.durMed
                                }
                            }

                            HoverHandler {
                                id: chipHover
                            }

                            Text {
                                anchors.centerIn: parent
                                text: chip.modelData.label
                                color: chip.locked ? Theme.outline : chip.passed ? Theme.onPrimaryContainerColor : chip.strength > 0.6 ? Theme.onPrimaryColor : Theme.onSurfaceColor
                                opacity: chip.locked ? 0.6 : 1
                                font.pixelSize: Math.round(chip.height * 0.54)
                                font.family: Theme.fontFamily
                            }
                        }
                    }
                }
            }
        }
    }

    Loader {
        id: tipLoader
        parent: Window.contentItem
        anchors.fill: parent
        z: 1000
        active: root.tipInfo !== null
        visible: root.visible

        sourceComponent: Component {
            Item {
                id: ov

                property real ax: 0
                property real ay: 0
                property real cw: 0
                property real ch: 0

                function place() {
                    if (!root.tipChip)
                        return;
                    const p = root.tipChip.mapToItem(null, 0, 0);
                    ax = p.x;
                    ay = p.y;
                    cw = root.tipChip.width;
                    ch = root.tipChip.height;
                }

                onWidthChanged: place()
                onHeightChanged: place()
                Component.onCompleted: place()

                Connections {
                    target: root

                    function onTipChipChanged() {
                        ov.place();
                    }
                }

                Rectangle {
                    id: tip

                    readonly property var d: root.tipInfo
                    readonly property real wantW: tipCol.implicitWidth + Theme.sp3 * 2
                    readonly property real wantH: tipCol.implicitHeight + Theme.sp2 * 2
                    readonly property bool flipUp: ov.ay + ov.ch + 8 + wantH > ov.height - 8
                    property real enter: root.tipShown ? 1 : 0

                    width: wantW
                    height: wantH
                    x: Math.round(Math.max(8, Math.min(ov.ax + ov.cw / 2 - wantW / 2, ov.width - wantW - 8)))
                    y: Math.round(flipUp ? ov.ay - 8 - wantH + (1 - enter) * 4 : ov.ay + ov.ch + 8 - (1 - enter) * 4)
                    opacity: enter
                    visible: opacity > 0.01
                    radius: Theme.radiusMd
                    color: Theme.level3
                    border.width: 1
                    border.color: Theme.outlineVariant
                    clip: true

                    Behavior on enter {
                        NumberAnimation {
                            duration: Theme.durFast
                            easing.type: Easing.OutCubic
                        }
                    }

                    Behavior on width {
                        enabled: tip.opacity > 0.5
                        NumberAnimation {
                            duration: Theme.durMed
                            easing.type: Easing.OutCubic
                        }
                    }

                    Behavior on height {
                        enabled: tip.opacity > 0.5
                        NumberAnimation {
                            duration: Theme.durMed
                            easing.type: Easing.OutCubic
                        }
                    }

                    Behavior on x {
                        enabled: tip.opacity > 0.5
                        NumberAnimation {
                            duration: Theme.durMed
                            easing.type: Easing.OutCubic
                        }
                    }

                    Behavior on y {
                        enabled: tip.opacity > 0.5 && root.tipShown
                        NumberAnimation {
                            duration: Theme.durMed
                            easing.type: Easing.OutCubic
                        }
                    }

                    Column {
                        id: tipCol
                        x: Theme.sp3
                        y: Theme.sp2
                        spacing: 2

                        Row {
                            spacing: Theme.sp2

                            Text {
                                text: tip.d.label
                                color: Theme.onSurfaceColor
                                font.pixelSize: Theme.ui(16)
                                font.family: Theme.fontFamily
                            }

                            Txt {
                                role: "micro"
                                anchors.verticalCenter: parent.verticalCenter
                                text: tip.d.locked ? "LOCKED" : tip.d.passed ? "PASSED" : tip.d.focused ? "TRAINING" : ""
                                color: tip.d.passed ? Theme.primary : Theme.onSurfaceVariantColor
                                visible: text !== ""
                            }
                        }

                        Txt {
                            role: "caption"
                            visible: !tip.d.locked
                            text: tip.d.tries === 0 ? "No attempts yet" : "Tries  " + tip.d.tries
                            color: Theme.onSurfaceVariantColor
                        }

                        Txt {
                            role: "caption"
                            visible: !tip.d.locked && tip.d.tries > 0
                            text: "Accuracy  " + Math.round(tip.d.acc * 100) + "%"
                            color: tip.d.acc < 0.95 ? Theme.error : Theme.onSurfaceVariantColor
                        }

                        Txt {
                            role: "caption"
                            visible: !tip.d.locked && tip.d.tries > 0
                            text: "Speed  " + Math.round(tip.d.wpm) + " / " + Math.round(root.engine.targetWpm) + " wpm"
                            color: tip.d.wpm >= root.engine.targetWpm ? Theme.primary : Theme.onSurfaceVariantColor
                        }

                        Txt {
                            role: "caption"
                            visible: tip.d.locked
                            text: "Pass earlier phases to unlock"
                            color: Theme.onSurfaceVariantColor
                        }
                    }
                }
            }
        }
    }
}
