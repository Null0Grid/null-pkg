// An ordinary button
import QtQuick
Rectangle {
    id: button
    property var login
    property var look: login.look
    width: 360; height: 48; radius: 6
    color: look.accent
    border.width: activeFocus ? 3 : 0; border.color: look.ink
    opacity: hover.hovered && look.mode !== "white" ? 0.88 : 1
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: "Sign in"
    Accessible.onPressAction: login.signIn()
    Keys.onReturnPressed: login.signIn()
    Keys.onEnterPressed: login.signIn()
    Keys.onSpacePressed: login.signIn()
    Text { anchors.centerIn: parent; text: button.login.busy ? "Checking" : "Sign in"; color: button.look.onAccent; font.family: "Space Grotesk"; font.pixelSize: 19; font.weight: Font.DemiBold }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: button.login.signIn() }
}
