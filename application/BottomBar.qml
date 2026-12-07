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
    readonly property real edgeInset: notchPadding + 6
    readonly property real itemGap: 10

    readonly property real topLine: radius
    readonly property real cc: thickness / 2 + radius / 2
    readonly property real fullFloorY: Math.min(thickness / 2 + radius / 2 + buttonSize / 2 + notchPadding, thickness)
    readonly property real fullDepth: Math.max(0, fullFloorY - topLine)

    property Item target: goalButton
    property bool notchOpen: false
    property real notchProgress: notchOpen ? 1 : 0
    readonly property real depth: fullDepth * notchProgress

    property bool lagAnimated: true
    property real lagL: 0
    property real lagR: 0
    readonly property real spanL: target.x - notchPadding
    readonly property real spanR: target.x + target.width + notchPadding
    readonly property real cutL: spanL + lagL
    readonly property real cutR: spanR + lagR

    readonly property Item hoveredItem: {
        if (goalButton.visible && goalButton.hovered)
            return goalButton;
        if (layoutButton.hovered)
            return layoutButton;
        if (host.hovered)
            return target;
        return null;
    }

    readonly property string outlinePath: buildPath()

    function buildPath() {
        const R = radius;
        const W = length;
        const H = thickness;
        const T = topLine;
        const f = T + depth;
        const l = cutL;
        const r = cutR;
        const open = depth > 0.5;
        const mergedL = open && R > 0 && l < R;
        const mergedR = open && R > 0 && r > W - R;
        const rt = Math.min(notchRadius, depth / 2);

        const head = mergedL ? `M 0 ${H} L 0 0` : `M 0 ${H} L 0 0 Q 0 ${R} ${R} ${R}`;
        const tail = mergedR ? ` L ${W} ${H} Z` : ` L ${W - R} ${R} Q ${W} ${R} ${W} 0 L ${W} ${H} Z`;

        let body = "";
        if (open) {
            if (mergedL) {
                const xs = Math.max(0, l);
                const t = Math.sqrt(xs / R);
                const ys = R * (2 * t - t * t);
                const rb = Math.min(notchRadiusBottom, (r - xs) / 2, Math.max(0, f - ys));
                const rj = Math.min(notchRadius, Math.max(0, f - rb - ys));
                const chord = Math.hypot(xs, ys);
                const s = chord > 0 ? Math.min(0.5, rj / chord) : 0;
                if (rj > 0.5 && s > 0) {
                    const u = 1 - s;
                    body += ` Q 0 ${u * t * R} ${u * u * xs} ${2 * u * s * t * R + u * u * ys}`;
                    body += ` Q ${xs} ${ys} ${xs} ${ys + rj}`;
                } else {
                    body += ` Q 0 ${t * R} ${xs} ${ys}`;
                }
                body += ` L ${xs} ${f - rb} Q ${xs} ${f} ${xs + rb} ${f}`;
            } else {
                const rtL = Math.min(rt, Math.max(0, l - R));
                const rbL = Math.min(notchRadiusBottom, (r - l) / 2, Math.max(0, depth - rtL));
                body += ` L ${l - rtL} ${T} Q ${l} ${T} ${l} ${T + rtL}`;
                body += ` L ${l} ${f - rbL} Q ${l} ${f} ${l + rbL} ${f}`;
            }

            if (mergedR) {
                const xe = Math.min(W, r);
                const t = Math.sqrt((W - xe) / R);
                const ye = R * (2 * t - t * t);
                const rb = Math.min(notchRadiusBottom, (xe - Math.max(0, l)) / 2, Math.max(0, f - ye));
                const rj = Math.min(notchRadius, Math.max(0, f - rb - ye));
                const chord = Math.hypot(W - xe, ye);
                const s = chord > 0 ? Math.min(0.5, rj / chord) : 0;
                body += ` L ${xe - rb} ${f} Q ${xe} ${f} ${xe} ${f - rb}`;
                if (rj > 0.5 && s > 0) {
                    const k = (1 - s) * (1 - s);
                    const bx = k * xe + (1 - k) * W;
                    const by = k * ye + 2 * s * (1 - s) * t * R;
                    body += ` L ${xe} ${ye + rj} Q ${xe} ${ye} ${bx} ${by}`;
                    body += ` Q ${W} ${(1 - s) * t * R} ${W} 0`;
                } else {
                    body += ` L ${xe} ${ye} Q ${W} ${t * R} ${W} 0`;
                }
            } else {
                const rtR = Math.min(rt, Math.max(0, W - R - r));
                const rbR = Math.min(notchRadiusBottom, (r - l) / 2, Math.max(0, depth - rtR));
                body += ` L ${r - rbR} ${f} Q ${r} ${f} ${r} ${f - rbR}`;
                body += ` L ${r} ${T + rtR} Q ${r} ${T} ${r + rtR} ${T}`;
            }
        }
        return head + body + tail;
    }

    function pickLayout(item) {
        engine.selectLayout(item.layout, item.variant);
        notchOpen = false;
    }

    function scrollToCurrent() {
        const idx = engine.layouts.findIndex(l => l.key === engine.layoutId);
        if (idx >= 0)
            layoutList.positionViewAtIndex(idx, ListView.Center);
    }

    onHoveredItemChanged: {
        if (!hoveredItem) {
            closeTimer.restart();
            return;
        }
        const keep = notchOpen;
        const oldL = cutL;
        const oldR = cutR;
        target = hoveredItem;
        lagAnimated = false;
        lagL = keep ? oldL - spanL : 0;
        lagR = keep ? oldR - spanR : 0;
        lagAnimated = true;
        lagL = 0;
        lagR = 0;
        closeTimer.stop();
        notchOpen = true;
    }

    onNotchOpenChanged: if (notchOpen && target === layoutButton)
        Qt.callLater(scrollToCurrent)

    Behavior on notchProgress {
        SpringAnimation {
            spring: 4
            damping: 0.25
            epsilon: 0.25
        }
    }

    Behavior on lagL {
        enabled: root.lagAnimated
        SpringAnimation {
            spring: 3
            damping: 0.4
            epsilon: 0.25
        }
    }

    Behavior on lagR {
        enabled: root.lagAnimated
        SpringAnimation {
            spring: 3
            damping: 0.4
            epsilon: 0.25
        }
    }

    Timer {
        id: closeTimer
        interval: 260
        onTriggered: root.notchOpen = false
    }

    component BarButton: Rectangle {
        id: bb
        property string caption
        readonly property bool hovered: bbHover.hovered
        property bool lit: false

        width: Math.min(260, txt.implicitWidth + 36)
        height: 40
        radius: height / 2

        HoverHandler {
            id: bbHover
        }

        Text {
            id: txt
            anchors.centerIn: parent
            width: Math.min(implicitWidth, bb.width - 36)
            elide: Text.ElideRight
            text: bb.caption
            font.family: Theme.uiFamily
            font.pixelSize: Theme.ui(14)
            font.bold: true
            color: bb.lit ? Theme.primary : Theme.onSurfaceVariantColor

            Behavior on color {
                ColorAnimation {
                    duration: 150
                }
            }
        }
    }

    component RoundButton: Rectangle {
        id: rb
        property string glyph
        signal clicked

        width: 34
        height: 34
        radius: 17
        color: area.pressed ? Theme.primary : (area.containsMouse ? Theme.surfaceContainerHigh : Theme.surfaceContainerHighest)

        Behavior on color {
            ColorAnimation {
                duration: 100
            }
        }

        Text {
            anchors.centerIn: parent
            text: rb.glyph
            font.family: Theme.uiFamily
            font.pixelSize: Theme.ui(16)
            color: area.pressed ? Theme.onPrimaryColor : Theme.onSurfaceColor
        }

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: {
                rb.clicked();
                holdTimer.restart();
            }
            onReleased: {
                holdTimer.stop();
                repeatTimer.stop();
            }
            onCanceled: {
                holdTimer.stop();
                repeatTimer.stop();
            }
        }

        Timer {
            id: holdTimer
            interval: 380
            onTriggered: repeatTimer.start()
        }

        Timer {
            id: repeatTimer
            interval: 80
            repeat: true
            onTriggered: rb.clicked()
        }
    }

    component Stepper: Item {
        id: st
        property string title
        property string hint
        property real value
        property string unit
        property real progress: -1
        signal step(int dir)

        width: parent ? parent.width : 0
        height: progress >= 0 ? 78 : 56

        Column {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.topMargin: 2
            spacing: 3

            Text {
                text: st.title
                font.family: Theme.uiFamily
                font.pixelSize: Theme.ui(14)
                font.weight: Font.Medium
                color: Theme.onSurfaceColor
            }

            Text {
                text: st.hint
                font.family: Theme.uiFamily
                font.pixelSize: Theme.ui(11)
                color: Theme.onSurfaceVariantColor
                opacity: 0.75
            }
        }

        Row {
            anchors.right: parent.right
            anchors.top: parent.top
            spacing: 6

            RoundButton {
                glyph: "−"
                onClicked: st.step(-1)
            }

            Column {
                width: 54
                height: 34
                spacing: 0

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: Math.round(st.value)
                    font.family: Theme.uiFamily
                    font.pixelSize: Theme.ui(16)
                    font.bold: true
                    color: Theme.onSurfaceColor
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: st.unit
                    font.family: Theme.uiFamily
                    font.pixelSize: Theme.ui(9)
                    color: Theme.onSurfaceVariantColor
                }
            }

            RoundButton {
                glyph: "+"
                onClicked: st.step(1)
            }
        }

        Rectangle {
            visible: st.progress >= 0
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 4
            height: 6
            radius: 3
            color: Theme.surfaceContainerHighest

            Rectangle {
                width: Math.max(parent.height, parent.width * Math.max(0, Math.min(1, st.progress)))
                height: parent.height
                radius: 3
                color: Theme.primary
                visible: st.progress > 0

                Behavior on width {
                    NumberAnimation {
                        duration: 250
                        easing.type: Easing.OutCubic
                    }
                }
            }
        }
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

    BarButton {
        id: goalButton
        color: root.colour
        visible: root.engine.training
        caption: Math.round(root.engine.targetWpm) + " wpm  |  " + Math.round(root.engine.dailyGoal) + " min"
        lit: root.notchOpen && root.target === goalButton
        x: root.edgeInset
        y: Math.round(root.cc - height / 2)
    }

    BarButton {
        id: layoutButton
        color: root.colour
        caption: root.engine.layoutLabel
        lit: root.notchOpen && root.target === layoutButton
        x: goalButton.visible ? goalButton.x + goalButton.width + root.itemGap : root.edgeInset
        y: Math.round(root.cc - height / 2)
    }

    Rectangle {
        id: host
        readonly property bool hovered: hostHover.hovered
        readonly property bool shown: root.notchOpen
        readonly property Item content: root.target === goalButton ? goalContent : layoutsContent
        readonly property real pad: 8
        readonly property real wantW: content.implicitWidth + pad * 2
        readonly property real wantH: content.implicitHeight + pad * 2
        readonly property bool present: shown || enter > 0.01
        readonly property real cm: (root.cutL + root.cutR) / 2
        property real enter: shown ? 1 : 0
        property bool settled: false
        property real w: wantW
        property real h: wantH

        width: present ? Math.max(0, w) : 0
        height: present ? Math.max(0, h) : 0
        x: Math.round(Math.max(8, Math.min(cm - width / 2, root.length - width - 8)))
        y: Math.round(root.radius - root.popupGap - height + (1 - enter) * 8)
        radius: 20
        color: root.colour
        border.width: 1
        border.color: Theme.outlineVariant
        clip: true
        opacity: enter
        visible: present && width > 0.5 && height > 0.5

        onShownChanged: {
            if (shown)
                Qt.callLater(() => host.settled = host.shown);
            else
                settled = false;
        }

        Behavior on enter {
            NumberAnimation {
                duration: 170
                easing.type: Easing.OutCubic
            }
        }

        Behavior on w {
            enabled: host.settled
            SpringAnimation {
                spring: 3
                damping: 0.4
                epsilon: 0.25
            }
        }

        Behavior on h {
            enabled: host.settled
            SpringAnimation {
                spring: 3
                damping: 0.4
                epsilon: 0.25
            }
        }

        HoverHandler {
            id: hostHover
        }

        Item {
            id: layoutsContent
            readonly property bool on: root.target === layoutButton

            implicitWidth: 264
            implicitHeight: Math.min(372, layoutList.contentHeight)
            width: implicitWidth
            height: implicitHeight
            anchors.centerIn: parent
            opacity: on ? 1 : 0
            visible: opacity > 0.01

            Behavior on opacity {
                NumberAnimation {
                    duration: 150
                }
            }

            ListView {
                id: layoutList
                anchors.fill: parent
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
                    color: rowArea.containsMouse ? Theme.surfaceContainerHigh : "transparent"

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
                        id: rowArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.pickLayout(row.modelData)
                    }
                }
            }
        }

        Item {
            id: goalContent
            readonly property bool on: root.target === goalButton

            implicitWidth: 304
            implicitHeight: goalCol.implicitHeight + 16
            width: implicitWidth
            height: implicitHeight
            anchors.centerIn: parent
            opacity: on ? 1 : 0
            visible: opacity > 0.01

            Behavior on opacity {
                NumberAnimation {
                    duration: 150
                }
            }

            Column {
                id: goalCol
                x: 8
                y: 8
                width: parent.width - 16
                spacing: 10

                Stepper {
                    title: "Target speed"
                    hint: "Speed needed to pass a phase"
                    value: root.engine.targetWpm
                    unit: "wpm"
                    onStep: dir => root.engine.targetWpm += dir * 5
                }

                Rectangle {
                    width: parent.width
                    height: 1
                    color: Theme.outlineVariant
                }

                Stepper {
                    title: "Daily goal"
                    hint: Math.round(root.engine.dailyMinutes) + " of " + Math.round(root.engine.dailyGoal) + " min today"
                    value: root.engine.dailyGoal
                    unit: "min"
                    progress: root.engine.dailyMinutes / Math.max(1, root.engine.dailyGoal)
                    onStep: dir => root.engine.dailyGoal += dir * 5
                }
            }
        }
    }
}
