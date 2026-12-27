// An ordinary progress bar
import QtQuick
Rectangle {
    id: bar
    property var look
    property real value: 0
    width: 360; height: look.mode === "white" ? 12 : 6; radius: height / 2
    color: look.mode === "dark" ? "#202638" : "#ffffff"
    border.width: look.mode === "white" ? 2 : look.mode === "color" ? 1 : 0; border.color: look.accent
    Rectangle { width: Math.max(parent.height, parent.width * bar.value); height: parent.height; radius: parent.radius; color: bar.look.accent }
}
