// The skyline. power runs from 0 (dark) to 1: every block lights from the street up, some sooner.
import QtQuick
import "Towers.js" as Towers
Item {
    id: city
    property string mode
    property var look
    property real power: 0
    default property alias sign: board.data
    readonly property alias board: board
    width: 1920; height: 1080
    Image { source: city.mode + "/off.png"; anchors.fill: parent }
    Repeater {
        model: Towers[city.mode]
        Item {
            id: block
            required property int index
            required property var modelData
            readonly property int roof: modelData[2]
            readonly property int floors: Math.ceil((972 - roof - 16) / 28)
            readonly property real wait: ((index * 7) % 13) / 13 * 0.45      // a fixed shuffle
            readonly property real up: Math.max(0, Math.min(1, (city.power - wait) / 0.55))
            readonly property int lit: Math.round(up * (floors + 8))         // the towers behind reach higher
            x: modelData[0]; width: modelData[1]
            y: roof + 9 + (floors - lit) * 28                                // whole floors only
            height: Math.max(0, 1080 - y)
            visible: lit > 0
            clip: true
            Image { source: city.mode + "/lit.png"; x: -block.x; y: -block.y }
        }
    }
    // the rooftop sign
    Rectangle { x: 830; y: 500; width: 8; height: 62; color: board.border.color }
    Rectangle { x: 1082; y: 500; width: 8; height: 62; color: board.border.color }
    Repeater {   // light around the sign
        model: city.look.glow ? 5 : 0
        Rectangle {
            required property int index
            anchors.centerIn: board
            width: board.width + (index + 1) * 12; height: board.height + (index + 1) * 12
            radius: 10 + index * 6
            color: "transparent"; border.width: 6; border.color: board.border.color
            opacity: 0.16 - index * 0.03
        }
    }
    Rectangle {
        id: board
        x: 610; y: 170; width: 700; height: 330
        color: city.look.panel
        radius: 6
        border.width: 4
        border.color: city.look.accent
    }
}
