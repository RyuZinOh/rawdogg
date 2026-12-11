pragma ComponentBehavior: Bound
import QtQuick
import rawdogg

Item {
    id: root

    required property var cells
    property real cell: 16
    property real gap: 4
    property int total: 0
    property int activeDays: 0
    property int bestStreak: 0
    property int streak: 0
    property int hoverIndex: -1
    property Item hoverItem: null
    property var tipData: null
    property real tipX: 0
    property real tipY: 0

    readonly property int weeks: Math.max(1, Math.ceil(cells.length / 7))
    readonly property real gridW: weeks * cell + (weeks - 1) * gap
    readonly property real gridH: 7 * cell + 6 * gap
    readonly property real labelW: Math.ceil(dayMetrics.advanceWidth)
    readonly property real sideW: Theme.sp2 + labelW
    readonly property real gridY: header.height + Theme.sp3
    readonly property var dayNames: ["", "Mon", "", "Wed", "", "Fri", ""]

    implicitWidth: sideW + gridW
    implicitHeight: gridY + gridH + Theme.sp3 + footer.height

    function levelColor(level) {
        if (level <= 0)
            return Theme.level2;
        const p = Theme.primary;
        return Qt.tint(Theme.level2, Qt.rgba(p.r, p.g, p.b, 0.2 + 0.8 * (level - 1) / 3));
    }

    function place() {
        if (!hoverItem)
            return;
        const p = hoverItem.mapToItem(null, 0, 0);
        tipX = p.x + hoverItem.width / 2;
        tipY = p.y;
    }

    TextMetrics {
        id: dayMetrics
        text: "Wed"
        font.pixelSize: Theme.ui(11)
    }

    Item {
        id: header
        x: root.sideW
        width: root.gridW
        height: headerRow.implicitHeight

        Row {
            id: headerRow
            anchors.right: parent.right
            spacing: Theme.sp6

            Text {
                color: Theme.onSurfaceVariantColor
                font.pixelSize: Theme.ui(12)
                text: root.streak + " day streak"
            }

            Text {
                color: Theme.onSurfaceVariantColor
                font.pixelSize: Theme.ui(12)
                text: root.bestStreak + " best streak"
            }
        }
    }

    Repeater {
        model: root.dayNames
        delegate: Text {
            required property string modelData
            required property int index
            x: 0
            y: root.gridY + index * (root.cell + root.gap) + (root.cell - height) / 2
            text: modelData
            color: Theme.onSurfaceVariantColor
            font.pixelSize: Theme.ui(11)
        }
    }

    Grid {
        id: grid
        x: root.sideW
        y: root.gridY
        rows: 7
        flow: Grid.TopToBottom
        rowSpacing: root.gap
        columnSpacing: root.gap

        Repeater {
            model: root.cells
            delegate: Rectangle {
                id: sq
                required property var modelData
                required property int index
                width: root.cell
                height: root.cell
                radius: 4
                visible: !modelData.future
                color: root.levelColor(modelData.level)
                border.width: root.hoverIndex === sq.index ? 1 : 0
                border.color: Theme.onSurfaceColor

                HoverHandler {
                    onHoveredChanged: {
                        if (hovered) {
                            root.hoverIndex = sq.index;
                            root.hoverItem = sq;
                            root.tipData = sq.modelData;
                            root.place();
                        } else if (root.hoverIndex === sq.index) {
                            root.hoverIndex = -1;
                        }
                    }
                }
            }
        }
    }

    Item {
        id: footer
        x: root.sideW
        y: root.gridY + root.gridH + Theme.sp3
        width: root.gridW
        height: Math.max(stats.implicitHeight, legend.implicitHeight)

        Row {
            id: stats
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.sp6

            Text {
                color: Theme.onSurfaceVariantColor
                font.pixelSize: Theme.ui(12)
                text: root.total + (root.total === 1 ? " test" : " tests")
            }

            Text {
                color: Theme.onSurfaceVariantColor
                font.pixelSize: Theme.ui(12)
                text: root.activeDays + (root.activeDays === 1 ? " active day" : " active days")
            }
        }

        Row {
            id: legend
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3

            Text {
                anchors.verticalCenter: parent.verticalCenter
                rightPadding: Theme.sp1
                text: "less"
                color: Theme.onSurfaceVariantColor
                font.pixelSize: Theme.ui(11)
            }

            Repeater {
                model: 5
                delegate: Rectangle {
                    id: lg
                    required property int index
                    width: 10
                    height: 10
                    radius: 4
                    anchors.verticalCenter: parent.verticalCenter
                    color: root.levelColor(lg.index)
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                leftPadding: Theme.sp1
                text: "more"
                color: Theme.onSurfaceVariantColor
                font.pixelSize: Theme.ui(11)
            }
        }
    }

    Rectangle {
        id: tip
        parent: Window.contentItem
        z: 2000
        readonly property bool on: root.hoverIndex >= 0 && root.tipData !== null
        readonly property real wantW: Math.max(tipTitle.implicitWidth, tipDate.implicitWidth) + Theme.sp3 * 2
        readonly property real wantH: tipCol.implicitHeight + Theme.sp2 * 2

        width: wantW
        height: wantH
        x: Math.round(Math.max(8, Math.min(root.tipX - width / 2, (parent ? parent.width : 0) - width - 8)))
        y: Math.round(root.tipY - height - 8 + (on ? 0 : 4))
        radius: Theme.radiusSm
        color: Theme.level4
        border.width: 1
        border.color: Theme.outlineVariant
        opacity: on ? 1 : 0
        visible: opacity > 0.01

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.durFast
                easing.type: Easing.OutCubic
            }
        }

        Behavior on y {
            enabled: tip.on
            NumberAnimation {
                duration: Theme.durFast
                easing.type: Easing.OutCubic
            }
        }

        Behavior on x {
            enabled: tip.on
            NumberAnimation {
                duration: Theme.durFast
                easing.type: Easing.OutCubic
            }
        }

        Column {
            id: tipCol
            x: Theme.sp3
            y: Theme.sp2
            spacing: 2

            Text {
                id: tipTitle
                text: {
                    const n = root.tipData ? root.tipData.count : 0;
                    return n === 0 ? "No tests" : n + (n === 1 ? " test" : " tests");
                }
                color: Theme.onSurfaceColor
                font.pixelSize: Theme.ui(14)
            }

            Text {
                id: tipDate
                text: root.tipData ? Qt.formatDate(new Date(root.tipData.date + "T00:00:00"), "ddd, d MMM yyyy") : ""
                color: Theme.onSurfaceVariantColor
                font.pixelSize: Theme.ui(12)
            }
        }
    }
}
