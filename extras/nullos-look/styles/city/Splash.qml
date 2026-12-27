// City, after signing in: the power comes on, floor by floor, as Plasma starts
import QtQuick
import "Look.js" as Look
import "Palette.js" as Palette
Rectangle {
    id: root
    property int stage: 0
    readonly property var look: Palette.modes[Look.mode]
    color: look.bg
    Steps { id: steps; stage: root.stage }
    City {
        id: view
        anchors.centerIn: parent
        scale: Math.max(root.width / 1920, root.height / 1080)
        mode: Look.mode; look: root.look
        power: 0.26 + 0.74 * Math.min(1, steps.progress / 0.9)
        Item {
            anchors.fill: parent
            opacity: 0
            NumberAnimation on opacity { from: 0; to: 1; duration: 300 }
            Text { anchors.horizontalCenter: parent.horizontalCenter; anchors.horizontalCenterOffset: 6; y: 70; text: "NULLOS"; textFormat: Text.PlainText
                   color: root.look.ink; font.family: "Silkscreen"; font.pixelSize: 96; font.letterSpacing: 12 }
            Text { anchors.horizontalCenter: parent.horizontalCenter; y: 212; text: steps.note; textFormat: Text.PlainText; color: root.look.quiet; font.family: "Null Mono"; font.pixelSize: 26
                   Accessible.role: Accessible.StaticText; Accessible.name: text }
            Rectangle { x: 48; y: 270; width: 604; height: 6; color: root.look.accent; opacity: root.look.mode === "white" ? 0 : 0.2 }
            Rectangle { x: 48; y: 270; width: 604 * steps.progress; height: 6; color: root.look.accent }
        }
    }
    // outside City, whose children go on the sign
    Image { anchors.centerIn: parent; scale: view.scale; source: "scene.jpg"; width: 1920; height: 1080; opacity: steps.closing ? 1 : 0
                Behavior on opacity { SequentialAnimation { PauseAnimation { duration: steps.still ? 0 : 500 } NumberAnimation { duration: steps.still ? 0 : 900; easing.type: Easing.InOutQuad } } } }
}
