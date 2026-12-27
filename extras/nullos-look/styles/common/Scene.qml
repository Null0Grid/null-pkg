// The mode's wallpaper, fading in over a splash at the end so the desktop opens on it
import QtQuick
Image {
    property bool closing
    property bool still
    anchors.fill: parent
    source: "scene.jpg"
    fillMode: Image.PreserveAspectCrop
    opacity: closing ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: still ? 0 : 900; easing.type: Easing.InOutQuad } }
}
