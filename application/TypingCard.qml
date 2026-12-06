import QtQuick
import rawdogg

Item {
    id: root
    required property TypingController engine
    property real fontSize: 40

    implicitHeight: col.implicitHeight

    function esc(s) {
        return s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
    }

    function render(clusters, idx, states) {
        let out = "";
        for (let i = 0; i < clusters.length; ++i) {
            const c = states[i] === 2 ? Theme.errorText : states[i] === 1 ? Theme.typedText : Theme.targetText;
            let t = "<font color='" + c + "'>" + esc(clusters[i]) + "</font>";
            if (i === idx)
                t = "<u>" + t + "</u>";
            out += t;
        }
        return out;
    }

    Column {
        id: col
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: 12

        Text {
            id: typing
            width: parent.width
            wrapMode: Text.WordWrap
            lineHeight: 0.85
            lineHeightMode: Text.ProportionalHeight
            textFormat: Text.StyledText
            text: root.render(root.engine.clusters, root.engine.clusterIndex, root.engine.clusterStates)
            font.pixelSize: root.fontSize
            font.family: Theme.fontFamily
        }

        Text {
            font.family: Theme.uiFamily
            visible: !root.engine.typable
            color: Theme.errorText
            font.pixelSize: 14 * Theme.uiScale
            text: "not typable on this layout: " + root.engine.unreachable
        }

        Text {
            font.family: Theme.uiFamily
            visible: root.engine.training && root.engine.lastResult !== ""
            color: root.engine.lastPassed ? Theme.typedText : Theme.errorText
            opacity: 0.8
            font.pixelSize: 12 * Theme.uiScale
            text: root.engine.lastPassed ? root.engine.lastResult : "not passed: " + root.engine.lastResult
        }
    }
}
