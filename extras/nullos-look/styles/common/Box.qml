// An ordinary password box: outline, text, show
import QtQuick
Rectangle {
    id: box
    property var login
    property var look: login.look
    property alias field: field
    width: 360; height: 48; radius: 6
    color: look.mode === "dark" ? "#151926" : "#ffffff"
    border.width: login.secret && login.secret.activeFocus ? 2 : 1
    border.color: login.bad ? look.bad : login.secret && login.secret.activeFocus ? look.accent : look.quiet
    Secret { id: field; login: box.login; x: 16; width: parent.width - 84; anchors.verticalCenter: parent.verticalCenter; size: 20; family: "Space Grotesk"; hint: "Password"; thin: true }
    Word { anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter; visible: field.count > 0
           look: box.look; font.family: "Space Grotesk"; font.pixelSize: 16; text: box.login.showing ? "Hide" : "Show"
           onPressed: { box.login.showing = !box.login.showing; box.login.secret.forceActiveFocus(); } }
}
