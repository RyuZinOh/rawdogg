pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import rawdogg

Item {
    id: root

    required property TypingController engine

    property real radius: 15
    property color colour: Theme.surfaceContainer

    readonly property real length: width
    readonly property real thickness: height

    readonly property real notchPadding: 4
    readonly property real notchRadius: 18
    readonly property real notchRadiusBottom: 30
    readonly property real buttonSize: 40
    readonly property real popupGap: 10
    readonly property real popupPad: 8

    readonly property real topLine: radius
    readonly property real cc: thickness / 2 + radius / 2
    readonly property real fullFloorY: Math.min(thickness / 2 + radius / 2 + buttonSize / 2 + notchPadding, thickness)
    readonly property real fullDepth: Math.max(0, fullFloorY - topLine)

    property bool notchOpen: false
    property real notchProgress: notchOpen ? 1 : 0
    readonly property real depth: fullDepth * notchProgress
    readonly property bool hoverActive: layoutButton.hovered || popup.hovered

    readonly property string outlinePath: buildPath()

    function buildPath() {
        const R = radius;
        const W = length;
        const H = thickness;
        const T = topLine;

        const head = `M 0 ${H} L 0 0 Q 0 ${R} ${R} ${R}`;
        const tail = ` L ${W - R} ${R} Q ${W} ${R} ${W} 0 L ${W} ${H} Z`;

        let body = "";
        if (depth > 0.5) {
            const f = T + depth;
            const l = layoutButton.x - notchPadding;
            const r = layoutButton.x + layoutButton.width + notchPadding;
            const rt = Math.min(notchRadius, depth / 2);
            const rb = Math.min(notchRadiusBottom, (r - l) / 2, Math.max(0, depth - rt));
            body += ` L ${l - rt} ${T} Q ${l} ${T} ${l} ${T + rt}`;
            body += ` L ${l} ${f - rb} Q ${l} ${f} ${l + rb} ${f}`;
            body += ` L ${r - rb} ${f} Q ${r} ${f} ${r} ${f - rb}`;
            body += ` L ${r} ${T + rt} Q ${r} ${T} ${r + rt} ${T}`;
        }
        return head + body + tail;
    }

    function pick(item) {
        engine.selectLayout(item.layout, item.variant);
        notchOpen = false;
    }

    function scrollToCurrent() {
        const idx = engine.layouts.findIndex(l => l.key === engine.layoutId);
        if (idx >= 0)
            list.positionViewAtIndex(idx, ListView.Center);
    }

    onHoverActiveChanged: {
        if (hoverActive) {
            closeTimer.stop();
            notchOpen = true;
        } else {
            closeTimer.restart();
        }
    }

    onNotchOpenChanged: if (notchOpen)
        Qt.callLater(scrollToCurrent)

    Behavior on notchProgress {
        SpringAnimation {
            spring: 4
            damping: 0.25
            epsilon: 0.25
        }
    }

    Timer {
        id: closeTimer
        interval: 220
        onTriggered: root.notchOpen = false
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            pathHints: ShapePath.PathSolid | ShapePath.PathNonIntersecting
            fillColor: root.colour
            strokeWidth: -1
            strokeColor: "transparent"

            PathSvg {
                path: root.outlinePath
            }
        }
    }

    Rectangle {
        id: layoutButton
        readonly property bool hovered: buttonHover.hovered
        width: Math.min(260, label.implicitWidth + 36)
        height: root.buttonSize
        radius: height / 2
        color: root.colour
        x: root.radius + root.notchPadding + root.notchRadius
        y: Math.round(root.cc - height / 2)

        HoverHandler {
            id: buttonHover
        }

        Text {
            id: label
            anchors.centerIn: parent
            width: Math.min(implicitWidth, parent.width - 36)
            elide: Text.ElideRight
            text: root.engine.layoutLabel
            font.family: Theme.uiFamily
            font.pixelSize: Theme.ui(14)
            font.bold: true
            color: root.notchOpen ? Theme.primary : Theme.onSurfaceVariantColor

            Behavior on color {
                ColorAnimation {
                    duration: 150
                }
            }
        }
    }
    Rectangle {
        id: popup
        readonly property bool hovered: popupHover.hovered
        property real enter: root.notchOpen ? 1 : 0

        width: 280
        height: Math.min(380, list.contentHeight + root.popupPad * 2)
        x: Math.round(Math.max(8, Math.min(layoutButton.x - root.notchPadding, root.length - width - 8)))
        y: Math.round(root.radius - root.popupGap - height + (1 - enter) * 8)
        radius: 20
        color: root.colour
        border.width: 1
        border.color: Theme.outlineVariant
        opacity: enter
        visible: enter > 0.01

        Behavior on enter {
            NumberAnimation {
                duration: 180
                easing.type: Easing.OutCubic
            }
        }

        HoverHandler {
            id: popupHover
        }

        ListView {
            id: list
            anchors.fill: parent
            anchors.margins: root.popupPad
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: root.engine.layouts

            delegate: Rectangle {
                id: row
                required property var modelData
                readonly property bool current: modelData.key === root.engine.layoutId

                width: ListView.view.width
                height: 34
                radius: 10
                color: area.containsMouse ? Theme.surfaceContainerHigh : "transparent"

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    anchors.right: code.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    elide: Text.ElideRight
                    text: (row.modelData.variant !== "" ? "    " : "") + row.modelData.title
                    color: row.current ? Theme.primary : Theme.onSurfaceColor
                    font.family: Theme.uiFamily
                    font.pixelSize: Theme.ui(11)
                }

                Text {
                    id: code
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.modelData.key
                    color: Theme.onSurfaceVariantColor
                    font.family: Theme.uiFamily
                    font.pixelSize: Theme.ui(9)
                }

                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.pick(row.modelData)
                }
            }
        }
    }
}
