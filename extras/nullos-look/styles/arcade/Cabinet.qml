// The cabinet from the boot menu: marquee, light tubes, and a screen to put things on.
// White mode is the same cabinet in ink.
import QtQuick
Item {
    id: cab
    property string mode
    default property alias content: screen.data
    readonly property bool white: mode === "white"
    // what is on the screen glows on black in every mode
    readonly property var crt: white ? { ink: "#ffffff", quiet: "#ffffff", accent: "#ffffff", onAccent: "#000000", second: "#ffffff", ok: "#ffffff", bad: "#ffffff", panel: "#000000" }
                                     : { ink: "#e8ecf5", quiet: "#a3abc0", accent: "#00e5ff", onAccent: "#0a0a0f", second: "#ff2e88", ok: "#39ff88", bad: "#ff2e88", panel: "#0c0e16" }
    readonly property var c: ({
        dark:  { side: "#0a0610", body: "#0c0814", top: "#d6246f", bottom: "#4a0f5c", name: "#ffffff", shade: "#1a0424", tubeA: "#00e5ff", tubeB: "#ff2e88", glass: "#050b10", rim: "#2a1838" },
        color: { side: "#cfe6f7", body: "#f4f9fd", top: "#ff9cc6", bottom: "#89cff0", name: "#ffffff", shade: "#b3265e", tubeA: "#4ea6e2", tubeB: "#ff78b2", glass: "#101a2b", rim: "#a5c9e4" },
        white: { side: "#ffffff", body: "#ffffff", top: "#ffffff", bottom: "#ffffff", name: "#000000", shade: "#ffffff", tubeA: "#000000", tubeB: "#000000", glass: "#000000", rim: "#000000" } })[mode]
    width: 1920; height: 1080
    Rectangle { x: -1000; y: -1000; width: 3920; height: 3080; color: cab.c.side }
    Rectangle { x: 300; y: -1000; width: 1320; height: 3080; color: cab.c.body }
    Rectangle {   // marquee
        x: 300; y: 0; width: 1320; height: 200
        gradient: Gradient { GradientStop { position: 0; color: cab.c.top } GradientStop { position: 1; color: cab.c.bottom } }
        Rectangle { y: 196; width: parent.width; height: 6; color: cab.white ? "#000000" : cab.c.shade }
        Text { x: name.x + 6; y: name.y + 6; text: name.text; color: cab.c.shade; font: name.font }
        Text { id: name; anchors.centerIn: parent; anchors.horizontalCenterOffset: 10; text: "NULLOS"; color: cab.c.name; font.family: "Silkscreen"; font.pixelSize: 136; font.letterSpacing: 20 }
    }
    Repeater {   // tubes
        model: [[250, 20, 0], [220, 8, 1], [1650, 20, 0], [1692, 8, 1]]
        Item {
            required property var modelData
            x: modelData[0]; y: -1000; width: modelData[1]; height: 3080
            readonly property color ink: modelData[2] ? cab.c.tubeB : cab.c.tubeA
            Rectangle {
                visible: cab.mode === "dark"
                x: -26; width: parent.width + 52; height: parent.height; opacity: 0.3
                gradient: Gradient { orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: "transparent" } GradientStop { position: 0.5; color: ink } GradientStop { position: 1; color: "transparent" } }
            }
            Rectangle { anchors.fill: parent; color: parent.ink }
        }
    }
    Rectangle {
        id: screen
        x: 360; y: 240; width: 1200; height: 730
        radius: 56
        color: cab.c.glass
        border.width: 6; border.color: cab.c.rim
    }
    Item {   // scan lines, over everything on the screen
        visible: !cab.white
        x: 366; y: 296; width: 1188; height: 620
        Repeater { model: 104; Rectangle { required property int index; y: index * 6; width: 1188; height: 2; color: "#000000"; opacity: 0.22 } }
    }
}
