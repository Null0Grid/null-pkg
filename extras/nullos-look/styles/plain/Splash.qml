// Plain, after signing in: a name and a progress bar
import QtQuick
import "Look.js" as Look
import "Palette.js" as Palette
Rectangle {
    id: root
    property int stage: 0
    readonly property var look: Palette.modes[Look.mode]
    color: look.bg
    Steps { id: steps; stage: root.stage }
    Column {
        anchors.centerIn: parent
        scale: Math.max(0.68, Math.min(root.width / 1920, root.height / 1080))
        spacing: 26
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "nullos"; color: root.look.ink; font.family: "Space Grotesk"; font.pixelSize: 56; font.weight: Font.Medium }
        Bar { anchors.horizontalCenter: parent.horizontalCenter; look: root.look; value: steps.progress }
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: steps.label; color: root.look.quiet; font.family: "Space Grotesk"; font.pixelSize: 20
               Accessible.role: Accessible.StaticText; Accessible.name: text }
    }
    Scene { closing: steps.closing; still: steps.still }
}
