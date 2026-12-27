// A short list that opens upwards from a word: people, sessions.
import QtQuick

Rectangle {
    id: pick
    property var look
    property var entries: []        // [{ text, value }]
    property var from: null         // focus goes back here
    signal chosen(var value)
    function open(back) { from = back; visible = true; list.currentIndex = 0; list.forceActiveFocus(); }
    function close() { visible = false; if (from) from.forceActiveFocus(); }
    visible: false
    z: 10
    width: list.contentItem.childrenRect.width + 2
    height: Math.min(8, entries.length) * 48 + 2
    color: look.panel
    border.color: look.accent
    border.width: 1
    ListView {
        id: list
        anchors.fill: parent
        anchors.margins: 1
        clip: true
        model: pick.entries
        keyNavigationWraps: true
        Keys.onEscapePressed: pick.close()
        Keys.onReturnPressed: { const v = pick.entries[currentIndex].value; pick.close(); pick.chosen(v); }
        Keys.onEnterPressed: { const v = pick.entries[currentIndex].value; pick.close(); pick.chosen(v); }
        delegate: Rectangle {
            required property var modelData
            required property int index
            width: Math.max(label.implicitWidth + 40, 260)
            height: 48
            color: ListView.isCurrentItem ? pick.look.accent : "transparent"
            Text {
                id: label
                anchors.verticalCenter: parent.verticalCenter
                x: 20
                text: modelData.text
                textFormat: Text.PlainText
                color: parent.ListView.isCurrentItem ? pick.look.onAccent : pick.look.ink
                font.family: "Null Mono"
                font.pixelSize: 24
            }
            Accessible.role: Accessible.MenuItem
            Accessible.name: modelData.text
            HoverHandler { onHoveredChanged: if (hovered) list.currentIndex = index }
            TapHandler { onTapped: { const v = modelData.value; pick.close(); pick.chosen(v); } }
        }
    }
}
