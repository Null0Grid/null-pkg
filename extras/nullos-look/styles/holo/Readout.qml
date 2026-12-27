// A bracketed panel of label and value lines
import QtQuick
Item {
    id: panel
    property var look
    property var rows: []       // [label, value]
    property bool flip: false
    width: 380; height: rows.length * 74 + 16
    Rectangle { x: panel.flip ? panel.width - 2 : 0; width: 2; height: parent.height; color: panel.look.frame }
    Rectangle { x: panel.flip ? panel.width - 24 : 0; width: 24; height: 2; color: panel.look.frame }
    Rectangle { x: panel.flip ? panel.width - 24 : 0; y: parent.height - 2; width: 24; height: 2; color: panel.look.frame }
    Repeater {
        model: panel.rows
        Column {
            required property var modelData
            required property int index
            x: panel.flip ? panel.width - 28 - width : 28
            y: 14 + index * 74
            Text { text: modelData[0]; color: panel.look.quiet; font.family: "Null Mono"; font.pixelSize: 20; anchors.right: panel.flip ? parent.right : undefined; textFormat: Text.PlainText }
            Text { text: modelData[1]; color: modelData[2] || panel.look.ink; font.family: "Null Mono"; font.pixelSize: 28; anchors.right: panel.flip ? parent.right : undefined; textFormat: Text.PlainText }
        }
    }
}
