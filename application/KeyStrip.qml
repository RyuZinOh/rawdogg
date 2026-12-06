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
    spacing: 22
    Repeater {
        model: root.groups
        delegate: Column {
            id: grp
            required property var modelData
            readonly property bool hasFocus: modelData.items.some(u => u.focus)
            spacing: 6
            Text {
                text: grp.modelData.name.toUpperCase()
                color: grp.hasFocus ? Theme.onSurfaceColor : Theme.onSurfaceVariantColor
                font.family: Theme.uiFamily
                font.pixelSize: 10 * Theme.uiScale
                font.letterSpacing: 1.4
            }
            Row {
                spacing: 4
                Repeater {
                    model: grp.modelData.items
                    delegate: Rectangle {
                        id: chip
                        required property var modelData
                        readonly property real ratio: modelData.tries === 0 ? 0 : Math.min(1, modelData.wpm / Math.max(1, root.engine.targetWpm))
                        readonly property real strength: modelData.tries === 0 ? 0 : 0.12 + 0.88 * ratio
                        width: 28
                        height: 28
                        radius: 5
                        opacity: modelData.locked ? 0.45 : 1
                        color: modelData.locked ? Theme.surfaceContainerLow : Qt.tint(Theme.surfaceContainer, Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, strength))
                        border.width: modelData.focus ? 2 : 1
                        border.color: modelData.focus ? Theme.primary : modelData.passed ? Theme.primary : modelData.locked ? Theme.outlineVariant : Theme.outlineVariant
                        Behavior on color {
                            ColorAnimation {
                                duration: 200
                            }
                        }
                        Text {
                            anchors.centerIn: parent
                            text: chip.modelData.label
                            color: chip.modelData.locked ? Theme.outline : chip.strength > 0.6 ? Theme.onPrimaryColor : Theme.onSurfaceColor
                            font.pixelSize: 15
                            font.family: Theme.fontFamily
                            font.underline: chip.modelData.passed
                        }
                    }
                }
            }
        }
    }
}
