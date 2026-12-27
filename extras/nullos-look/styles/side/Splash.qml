// Side, after signing in: the same panel with a progress bar in it
import QtQuick
import "Look.js" as Look
import "Palette.js" as Palette
Rectangle {
    id: root
    property int stage: 0
    readonly property var look: Palette.modes[Look.mode]
    readonly property real u: Math.max(0.68, Math.min(width / 1920, height / 1080))
    readonly property real side: width > height ? 600 * u : width
    color: look.bg
    Steps { id: steps; stage: root.stage }
    Item {
        x: root.side; width: root.width - x; height: root.height; clip: true
        Image { anchors.fill: parent; source: "scene.jpg"; fillMode: Image.PreserveAspectCrop }
    }
    Rectangle {
        width: root.side; height: root.height; color: root.look.panel
        Rectangle { anchors.right: parent.right; width: Look.mode === "white" ? 2 : 1; height: parent.height; color: Look.mode === "white" ? "#000000" : root.look.quiet; opacity: Look.mode === "white" ? 1 : 0.3 }
        Item {
            anchors.centerIn: parent
            width: 360; height: 560; scale: root.u
            Text { y: 214; text: "Welcome"; color: root.look.ink; font.family: "Space Grotesk"; font.pixelSize: 40; font.weight: Font.DemiBold }
            Bar { y: 294; look: root.look; value: steps.progress }
            Text { y: 322; text: steps.label; color: root.look.quiet; font.family: "Space Grotesk"; font.pixelSize: 19
                   Accessible.role: Accessible.StaticText; Accessible.name: text }
        }
    }
    Scene { closing: steps.closing; still: steps.still }
}
