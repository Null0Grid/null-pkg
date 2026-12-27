// Card, after signing in: the same box with a progress bar in it
import QtQuick
import "Look.js" as Look
import "Palette.js" as Palette
Rectangle {
    id: root
    property int stage: 0
    readonly property var look: Palette.modes[Look.mode]
    color: look.bg
    Steps { id: steps; stage: root.stage }
    Image { anchors.fill: parent; source: "back.jpg"; fillMode: Image.PreserveAspectCrop }
    Rectangle {
        anchors.centerIn: parent
        width: 480; height: 424; radius: 10
        scale: Math.max(0.68, Math.min(root.width / 1920, root.height / 1080))
        color: root.look.panel
        border.width: Look.mode === "white" ? 2 : 1
        border.color: Look.mode === "dark" ? "#2a3148" : Look.mode === "color" ? "#a5c9e4" : "#000000"
        Text { x: 60; y: 142; text: "Welcome"; color: root.look.ink; font.family: "Space Grotesk"; font.pixelSize: 40; font.weight: Font.DemiBold }
        Bar { x: 60; y: 222; look: root.look; value: steps.progress }
        Text { x: 60; y: 250; text: steps.label; color: root.look.quiet; font.family: "Space Grotesk"; font.pixelSize: 19
               Accessible.role: Accessible.StaticText; Accessible.name: text }
    }
    Scene { closing: steps.closing; still: steps.still }
}
