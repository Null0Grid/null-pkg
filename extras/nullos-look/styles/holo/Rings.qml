// The projection: three rings, sixty lamps, and the two bolts that complete the Null mark.
// align 0 to 1 turns the rings into place; bolted slides the bolts in; lamps 0 to 60.
import QtQuick
Item {
    id: rings
    property string mode
    property var look
    property real align: 0
    property real bolted: 0
    property real lamps: 0
    property real spin: 0
    property color lamp: look.accent
    width: 1920; height: 1080
    readonly property int cx: 960
    readonly property int cy: 470
    // floor of light lines, and four traces running out from the rings
    Repeater { model: 24; Rectangle { required property int index; x: index * 80 + 40; width: 1; height: 1080; color: rings.look.frame; opacity: rings.mode === "white" ? 0 : 0.07 } }
    Repeater { model: 14; Rectangle { required property int index; y: index * 80 + 30; width: 1920; height: 1; color: rings.look.frame; opacity: rings.mode === "white" ? 0 : 0.07 } }
    Repeater {
        model: [[-1, -1], [1, -1], [-1, 1], [1, 1]]
        Item {
            id: trace
            required property var modelData
            readonly property int sx: modelData[0]
            readonly property int ty: rings.cy + modelData[1] * 230
            readonly property int x1: rings.cx + sx * 352
            readonly property int x2: rings.cx + sx * 500
            readonly property int y2: rings.cy + (modelData[1] < 0 ? -280 : 330)
            function bar(a, b) { return Math.min(a, b); }
            Rectangle { x: Math.min(trace.x1, trace.x2); y: trace.ty; width: 148; height: 2; color: rings.look.frame }
            Rectangle { x: trace.x2 - 1; y: Math.min(trace.ty, trace.y2); width: 2; height: Math.abs(trace.y2 - trace.ty) + 2; color: rings.look.frame }
            Rectangle { x: trace.sx > 0 ? trace.x2 : 0; y: trace.y2; width: 1920 - rings.cx - 500; height: 2; color: rings.look.frame }
            Rectangle {   // a pulse of light travelling out
                id: pulse
                property real t: 0
                NumberAnimation on t { from: 0; to: 1; duration: 2600; loops: Animation.Infinite }
                y: trace.y2 - 2; width: 60; height: 6; color: rings.look.ink
                x: trace.sx > 0 ? trace.x2 + t * 460 : trace.x2 - 60 - t * 460
                opacity: rings.mode === "white" ? 1 : 1 - t
            }
        }
    }
    Item {
        x: rings.cx - 450; y: rings.cy - 450; width: 900; height: 900
        Image { source: rings.mode + "/outer.png"; rotation: rings.spin * 0.4 + (1 - rings.align) * 70; smooth: true }
        Image { source: rings.mode + "/middle.png"; rotation: -rings.spin - (1 - rings.align) * 115; smooth: true }
        Image { source: rings.mode + "/inner.png"; rotation: rings.spin * 1.6 + (1 - rings.align) * 160; smooth: true }
        Image { source: rings.mode + "/mark.png"; opacity: rings.mode === "white" ? 1 : 0.35 + 0.65 * rings.bolted }
        Item {   // bolts come in along their own angle
            anchors.fill: parent
            opacity: rings.bolted > 0.02 ? (rings.mode === "white" ? 1 : rings.bolted) : 0
            Image { source: rings.mode + "/bolts.png"; x: (1 - rings.bolted) * 190; y: -(1 - rings.bolted) * 357 }
        }
        Repeater {
            model: 60
            Item {
                required property int index
                x: 450; y: 450; rotation: index * 6
                Rectangle { x: -3; y: -300; width: 6; height: 18; antialiasing: true
                    color: rings.lamp
                    visible: rings.mode !== "white" || index < rings.lamps
                    opacity: index < rings.lamps ? 1 : 0.18 }
            }
        }
    }
}
