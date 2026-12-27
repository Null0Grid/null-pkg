// Arcade, after signing in: a row of blocks fills up as Plasma starts
import QtQuick
import "Look.js" as Look
import "Palette.js" as Palette
Rectangle {
    id: root
    property int stage: 0
    color: Palette.modes[Look.mode].bg
    Steps { id: steps; stage: root.stage }
    Item {
        anchors.centerIn: parent
        width: 1920; height: 1080
        scale: Math.max(root.width / 1920, root.height / 1080)
        Cabinet {
            id: cab
            mode: Look.mode
            scale: root.width > root.height ? 1 : root.width / 1400 / parent.scale
            readonly property real filled: Math.min(1, steps.progress / 0.9)
            Pix { anchors.horizontalCenter: parent.horizontalCenter; y: 180; font.pixelSize: 72; font.letterSpacing: 8; color: cab.crt.ok
                  text: steps.closing ? "READY!" : "STAGE " + Math.max(1, root.stage - 1) }
            Text { anchors.horizontalCenter: parent.horizontalCenter; y: 290; text: steps.note; textFormat: Text.PlainText; color: cab.crt.quiet; font.family: "Null Mono"; font.pixelSize: 28
                   Accessible.role: Accessible.StaticText; Accessible.name: text }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter; y: 420; spacing: 12
                Repeater {
                    model: 16
                    Rectangle {
                        required property int index
                        readonly property bool on: cab.filled * 16 > index
                        width: 48; height: 72
                        color: on ? (steps.closing ? cab.crt.ok : cab.crt.accent) : "transparent"
                        border.width: 6
                        border.color: on ? color : cab.crt.quiet
                    }
                }
            }
        }
        Image { source: "scene.jpg"; width: 1920; height: 1080; opacity: steps.closing ? 1 : 0
                Behavior on opacity { SequentialAnimation { PauseAnimation { duration: steps.still ? 0 : 700 } NumberAnimation { duration: steps.still ? 0 : 700; easing.type: Easing.InOutQuad } } } }
    }
}
