// Holo, after signing in: the lamps count Plasma's start, then the rings open onto the desktop
import QtQuick
import "Look.js" as Look
import "Palette.js" as Palette
Rectangle {
    id: root
    property int stage: 0
    readonly property var look: Palette.modes[Look.mode]
    color: look.bg
    Steps { id: steps; stage: root.stage }
    function state(from, done) { return root.stage >= done ? "online" : root.stage >= from ? "starting" : "waiting"; }
    Item {
        anchors.centerIn: parent
        width: 1920; height: 1080
        scale: Math.max(root.width / 1920, root.height / 1080)
        Rings {
            id: view
            mode: Look.mode; look: root.look
            align: 1; bolted: 1
            lamps: 60 * steps.progress
            NumberAnimation on spin { from: 0; to: 360; duration: 24000; loops: Animation.Infinite; running: !steps.still }
            transformOrigin: Item.Center
            opacity: steps.closing ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: steps.still ? 0 : 900 } }
            Text { anchors.horizontalCenter: parent.horizontalCenter; anchors.horizontalCenterOffset: 6; y: 898; text: "NULLOS"; color: root.look.ink; font.family: "Silkscreen"; font.pixelSize: 56; font.letterSpacing: 12 }
            Text { anchors.horizontalCenter: parent.horizontalCenter; y: 976; text: steps.note; textFormat: Text.PlainText; color: root.look.quiet; font.family: "Null Mono"; font.pixelSize: 24
                   Accessible.role: Accessible.StaticText; Accessible.name: text }
            Readout { visible: root.width > root.height; x: 130; y: 340; look: root.look; rows: [["session", root.state(1, 3)], ["settings", root.state(3, 4)], ["desktop", root.state(4, 6)]] }
            Readout { visible: root.width > root.height; x: 1410; y: 340; look: root.look; flip: true
                rows: [["access", "granted", root.look.accent], ["loaded", Math.floor(steps.progress * 100) + "%"]] }
        }
        Image { source: "scene.jpg"; anchors.fill: parent; opacity: steps.closing ? 1 : 0; z: -1
                Behavior on opacity { NumberAnimation { duration: steps.still ? 0 : 900; easing.type: Easing.InOutQuad } } }
    }
}
