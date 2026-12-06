pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import rawdogg

Popup {
    id: root
    required property TypingController engine

    parent: Overlay.overlay
    anchors.centerIn: Overlay.overlay
    width: 440
    height: Math.min(540, (parent ? parent.height : 600) - 80)
    modal: true
    focus: true
    padding: 14
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    readonly property var filtered: {
        const q = search.text.trim().toLowerCase();
        const all = engine.layouts;
        if (q === "")
            return all;
        return all.filter(l => l.title.toLowerCase().includes(q) || l.key.toLowerCase().includes(q));
    }

    onOpened: {
        search.text = "";
        search.forceActiveFocus();
    }

    function pick(item) {
        engine.selectLayout(item.layout, item.variant);
        close();
    }

    background: Rectangle {
        color: Theme.surfaceContainer
        border.color: Theme.outlineVariant
        radius: 12
    }

    Overlay.modal: Rectangle {
        color: "#99000000"
    }

    contentItem: Item {
        TextField {
            id: search
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: 40
            placeholderText: "search layouts"
            color: Theme.onSurfaceColor
            placeholderTextColor: Theme.onSurfaceVariantColor
            font.family: Theme.uiFamily
            font.pixelSize: 15
            leftPadding: 12
            background: Rectangle {
                color: Theme.background
                radius: 8
                border.color: search.activeFocus ? Theme.primary : Theme.outlineVariant
            }
            onAccepted: {
                if (root.filtered.length > 0)
                    root.pick(root.filtered[0]);
            }
        }

        ListView {
            anchors.top: search.bottom
            anchors.topMargin: 10
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            clip: true
            model: root.filtered
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar {}

            delegate: Rectangle {
                id: row
                required property var modelData
                readonly property bool current: modelData.key === root.engine.layoutId

                width: ListView.view.width
                height: 36
                radius: 6
                color: hover.containsMouse ? Theme.surfaceContainerLow : "transparent"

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
                    font.pixelSize: 14
                }
                Text {
                    id: code
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.modelData.key
                    color: Theme.onSurfaceVariantColor
                    font.family: Theme.uiFamily
                    font.pixelSize: 12
                }
                MouseArea {
                    id: hover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.pick(row.modelData)
                }
            }
        }
    }
}
