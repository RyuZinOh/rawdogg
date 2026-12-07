pragma ComponentBehavior: Bound
import QtQuick
import rawdogg

Flow {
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

    spacing: Theme.sp6

    Repeater {
        model: root.groups

        delegate: Column {
            id: grp

            required property var modelData
            readonly property bool hasFocus: modelData.items.some(u => u.focus)

            spacing: Theme.sp2

            Txt {
                role: "overline"
                text: grp.modelData.name.toUpperCase()
                color: grp.hasFocus ? Theme.onSurfaceColor : Theme.onSurfaceVariantColor
            }

            Row {
                spacing: Theme.sp1

                Repeater {
                    model: grp.modelData.items

                    delegate: Rectangle {
                        id: chip

                        required property var modelData
                        readonly property real ratio: modelData.tries === 0 ? 0 : Math.min(1, modelData.wpm / Math.max(1, root.engine.targetWpm))
                        readonly property real strength: modelData.tries === 0 ? 0 : 0.12 + 0.88 * ratio
                        readonly property bool passed: modelData.passed
                        readonly property bool locked: modelData.locked

                        width: 28
                        height: 28
                        radius: Theme.radiusSm
                        opacity: locked ? 0.45 : 1
                        color: locked ? Theme.level1 : passed ? Theme.primaryContainer : Qt.tint(Theme.level2, Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, strength))
                        border.width: modelData.focus ? 2 : 1
                        border.color: modelData.focus ? Theme.primary : Theme.outlineVariant

                        Behavior on color {
                            ColorAnimation {
                                duration: Theme.durMed
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: chip.modelData.label
                            color: chip.locked ? Theme.outline : chip.passed ? Theme.onPrimaryContainerColor : chip.strength > 0.6 ? Theme.onPrimaryColor : Theme.onSurfaceColor
                            font.pixelSize: 15
                            font.family: Theme.fontFamily
                            font.underline: chip.passed
                        }
                    }
                }
            }
        }
    }
}
