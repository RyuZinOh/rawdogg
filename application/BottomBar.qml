pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import rawdogg

Item {
    id: root

    required property TypingController engine

    property real radius: 15
    property color colour: Theme.level2

    readonly property real length: width
    readonly property real thickness: height
    readonly property real notchPadding: 4
    readonly property real buttonSize: 40
    readonly property real pillRadius: buttonSize / 2
    readonly property real notchRadius: 18
    readonly property real notchRadiusBottom: pillRadius + notchPadding
    readonly property real popupGap: 10
    readonly property real edgeInset: notchPadding + 6
    readonly property real itemGap: 10
    readonly property real topLine: radius
    readonly property real fullFloorY: Math.min(thickness, thickness / 2 + radius / 2 + buttonSize / 2 + notchPadding)
    readonly property real cc: fullFloorY - notchPadding - buttonSize / 2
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
        Spring {
            spring: 4
            damping: 0.25
        }
    }

    Behavior on lagL {
        enabled: root.lagAnimated
        Spring {}
    }

    Behavior on lagR {
        enabled: root.lagAnimated
        Spring {}
    }

    Timer {
        id: closeTimer
        interval: 260
        onTriggered: root.notchOpen = false
    }

    component BarButton: Rectangle {
        id: bb
        default property alias content: row.data
        readonly property bool hovered: bbHover.hovered
        property bool lit: false
        width: row.implicitWidth + 32
        height: root.buttonSize
        radius: root.pillRadius

        HoverHandler {
            id: bbHover
        }

        Row {
            id: row
            anchors.centerIn: parent
            spacing: Theme.sp2
        }
    }

    component Unit: Row {
        id: un
        property string value
        property string unit
        property bool lit: false
        spacing: 3

        Txt {
            id: num
            role: "label"
            text: un.value
            color: un.lit ? Theme.primary : Theme.onSurfaceColor
            Behavior on color {
                ColorAnimation {
                    duration: Theme.durMed
                }
            }
        }

        Txt {
            role: "micro"
            anchors.baseline: num.baseline
            text: un.unit
            color: Theme.onSurfaceVariantColor
        }
    }

    component RoundButton: Rectangle {
        id: rb
        property string glyph
        signal clicked
        width: 34
        height: 34
        radius: Theme.radiusSm
        color: area.pressed ? Theme.primary : Qt.tint(Theme.level4, Qt.rgba(Theme.onSurfaceColor.r, Theme.onSurfaceColor.g, Theme.onSurfaceColor.b, area.containsMouse ? Theme.stateHover : 0))

        Behavior on color {
            ColorAnimation {
                duration: Theme.durFast
            }
        }

        Txt {
            role: "title"
            anchors.centerIn: parent
            text: rb.glyph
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

    component Control: Column {
        id: cn
        property string title
        property string unit
        property real value
        signal step(int dir)
        width: parent ? parent.width : 0
        spacing: Theme.sp2

        Txt {
            role: "overline"
            text: cn.title
            color: Theme.onSurfaceVariantColor
            opacity: 0.7
        }

        Item {
            width: cn.width
            height: 40

            RoundButton {
                glyph: "−"
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                onClicked: cn.step(-1)
            }

            Row {
                anchors.centerIn: parent
                spacing: Theme.sp1

                Txt {
                    id: big
                    role: "headline"
                    text: Math.round(cn.value)
                }

                Txt {
                    role: "caption"
                    anchors.baseline: big.baseline
                    text: cn.unit
                    color: Theme.onSurfaceVariantColor
                }
            }

            RoundButton {
                glyph: "+"
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                onClicked: cn.step(1)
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
        lit: root.notchOpen && root.target === goalButton
        x: root.edgeInset
        y: Math.round(root.cc - height / 2)

        Unit {
            anchors.verticalCenter: parent.verticalCenter
            value: Math.round(root.engine.targetWpm)
            unit: "wpm"
            lit: goalButton.lit
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 1
            height: 16
            color: Theme.outlineVariant
        }

        Unit {
            anchors.verticalCenter: parent.verticalCenter
            value: Math.round(root.engine.dailyGoal)
            unit: "min"
            lit: goalButton.lit
        }
    }

    BarButton {
        id: layoutButton
        color: root.colour
        lit: root.notchOpen && root.target === layoutButton
        x: goalButton.visible ? goalButton.x + goalButton.width + root.itemGap : root.edgeInset
        y: Math.round(root.cc - height / 2)

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(28, badge.implicitWidth + 14)
            height: 22
            radius: 4
            color: layoutButton.lit ? Theme.primaryContainer : Theme.level4

            Behavior on color {
                ColorAnimation {
                    duration: Theme.durMed
                }
            }

            Txt {
                id: badge
                role: "micro"
                anchors.centerIn: parent
                text: root.engine.layoutId
                color: layoutButton.lit ? Theme.onPrimaryContainerColor : Theme.onSurfaceVariantColor
            }
        }

        Txt {
            role: "label"
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, 170)
            elide: Text.ElideRight
            text: root.engine.layoutLabel
            color: layoutButton.lit ? Theme.primary : Theme.onSurfaceColor

            Behavior on color {
                ColorAnimation {
                    duration: Theme.durMed
                }
            }
        }
    }

    Rectangle {
        id: host
        readonly property bool hovered: hostHover.hovered
        readonly property bool shown: root.notchOpen
        readonly property Item content: root.target === goalButton ? goalContent : layoutsContent
        readonly property real pad: Theme.sp2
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
        radius: Theme.radiusMd
        color: Theme.level3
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
                duration: Theme.durMed
                easing.type: Easing.OutCubic
            }
        }

        Behavior on w {
            enabled: host.settled
            Spring {}
        }

        Behavior on h {
            enabled: host.settled
            Spring {}
        }

        HoverHandler {
            id: hostHover
        }

        Item {
            id: layoutsContent
            readonly property bool on: root.target === layoutButton
            implicitWidth: 288
            implicitHeight: Math.min(372, layoutList.contentHeight)
            width: implicitWidth
            height: implicitHeight
            anchors.centerIn: parent
            opacity: on ? 1 : 0
            visible: opacity > 0.01

            Behavior on opacity {
                NumberAnimation {
                    duration: Theme.durMed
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
                    readonly property bool isVariant: modelData.variant !== ""
                    width: ListView.view.width
                    height: 34
                    radius: Theme.radiusSm
                    color: current ? Theme.primaryContainer : Qt.rgba(Theme.onSurfaceColor.r, Theme.onSurfaceColor.g, Theme.onSurfaceColor.b, rowArea.containsMouse ? Theme.stateHover : 0)

                    Behavior on color {
                        ColorAnimation {
                            duration: Theme.durFast
                        }
                    }

                    Txt {
                        role: "caption"
                        anchors.left: parent.left
                        anchors.leftMargin: Theme.sp3 + (row.isVariant ? Theme.sp3 : 0)
                        anchors.right: tag.left
                        anchors.rightMargin: Theme.sp2
                        anchors.verticalCenter: parent.verticalCenter
                        elide: Text.ElideRight
                        text: row.modelData.title
                        color: row.current ? Theme.onPrimaryContainerColor : row.isVariant ? Theme.onSurfaceVariantColor : Theme.onSurfaceColor
                    }

                    Rectangle {
                        id: tag
                        anchors.right: parent.right
                        anchors.rightMargin: Theme.sp2
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(88, tagText.implicitWidth + 14)
                        height: 20
                        radius: 4
                        color: row.current ? Qt.alpha(Theme.onPrimaryContainerColor, 0.15) : Theme.level4

                        Txt {
                            id: tagText
                            role: "micro"
                            anchors.centerIn: parent
                            width: Math.min(implicitWidth, parent.width - 10)
                            elide: Text.ElideRight
                            text: row.modelData.key
                            color: row.current ? Theme.onPrimaryContainerColor : Theme.onSurfaceVariantColor
                        }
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
            implicitWidth: 280
            implicitHeight: goalCol.implicitHeight + 16
            width: implicitWidth
            height: implicitHeight
            anchors.centerIn: parent
            opacity: on ? 1 : 0
            visible: opacity > 0.01

            Behavior on opacity {
                NumberAnimation {
                    duration: Theme.durMed
                }
            }

            Column {
                id: goalCol
                x: Theme.sp2
                y: Theme.sp2
                width: parent.width - Theme.sp4
                spacing: Theme.sp4

                Control {
                    title: "TARGET SPEED"
                    unit: "wpm"
                    value: root.engine.targetWpm
                    onStep: dir => root.engine.targetWpm += dir * 5
                }

                Rectangle {
                    width: parent.width
                    height: 1
                    color: Theme.outlineVariant
                }

                Control {
                    title: "DAILY GOAL"
                    unit: "min"
                    value: root.engine.dailyGoal
                    onStep: dir => root.engine.dailyGoal += dir * 5
                }
            }
        }
    }
}
