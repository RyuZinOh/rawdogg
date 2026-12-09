import QtQuick
import rawdogg

Text {
    id: root

    property string role: "body"

    readonly property var roles: ({
            headline: {
                size: 26,
                weight: Font.Medium,
                spacing: 0
            },
            title: {
                size: 19,
                weight: Font.Medium,
                spacing: 0
            },
            label: {
                size: 16,
                weight: Font.Medium,
                spacing: 0.1
            },
            body: {
                size: 16,
                weight: Font.Normal,
                spacing: 0
            },
            caption: {
                size: 14,
                weight: Font.Normal,
                spacing: 0.2
            },
            micro: {
                size: 12,
                weight: Font.Normal,
                spacing: 0.3
            },
            overline: {
                size: 12,
                weight: Font.Medium,
                spacing: 1.2
            }
        })
    readonly property var spec: roles[role] ?? roles.body

    color: Theme.onSurfaceColor
    font.family: Theme.uiFamily
    font.pixelSize: Theme.ui(spec.size)
    font.weight: spec.weight
    font.letterSpacing: spec.spacing
}
