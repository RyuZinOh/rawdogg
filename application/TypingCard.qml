import QtQuick
import rawdogg

Item {
    id: root

    required property TypingController engine
    property real fontSize: 40
    readonly property real footerHeight: 84

    implicitHeight: fontSize * 3.2 + footerHeight

    function esc(s) {
        return s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
    }

    function render(clusters, idx, states) {
        let out = "";
        for (let i = 0; i < clusters.length; ++i) {
            const c = states[i] === 2 ? Theme.error : states[i] === 1 ? Theme.onSurfaceColor : Theme.outline;
            let t = "<font color='" + c + "'>" + esc(clusters[i]) + "</font>";
            if (i === idx)
                t = "<u>" + t + "</u>";
            out += t;
        }
        return out;
    }

    Text {
        id: typing
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        wrapMode: Text.WordWrap
        lineHeight: 0.85
        lineHeightMode: Text.ProportionalHeight
        textFormat: Text.StyledText
        text: root.render(root.engine.clusters, root.engine.clusterIndex, root.engine.clusterStates)
        font.pixelSize: root.fontSize
        font.family: Theme.fontFamily
    }

    Column {
        id: footer
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        spacing: Theme.sp1

        Txt {
            role: "body"
            visible: !root.engine.typable
            color: Theme.error
            text: "not typable on this layout: " + root.engine.unreachable
        }

        Txt {
            role: "caption"
            visible: root.engine.training && root.engine.lastResult !== ""
            color: root.engine.lastPassed ? Theme.onSurfaceColor : Theme.error
            opacity: 0.8
            text: root.engine.lastPassed ? root.engine.lastResult : "not passed: " + root.engine.lastResult
        }

        Txt {
            role: "caption"
            visible: root.engine.training
            color: Theme.onSurfaceVariantColor
            font.family: Theme.fontFamily
            lineHeight: 1.3
            text: root.engine.gateSummary
        }
    }
}
