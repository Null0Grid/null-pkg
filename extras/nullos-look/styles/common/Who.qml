// The name: press it to pick someone, or type one after "someone else"
import QtQuick
Item {
    id: who
    property var login
    property var look: login.look
    property int size: 32
    property string family: "Null Mono"
    property color ink: look.ink
    width: login.typedUser ? typed.width : picked.implicitWidth
    height: picked.implicitHeight
    Component.onCompleted: { login.whoItem = who; login.nameInput = typed; }
    function focusName() { (login.typedUser ? typed : picked).forceActiveFocus(); }
    Word {
        id: picked
        look: who.look
        visible: !who.login.typedUser
        text: who.login.user
        color: lit ? who.look.accent : who.ink
        font.family: who.family; font.pixelSize: who.size; font.bold: true
        Accessible.name: "Signing in as " + text + ". Change user"
        KeyNavigation.tab: who.login.secret
        onPressed: who.login.choosePerson()
    }
    TextInput {
        id: typed
        visible: who.login.typedUser
        width: Math.max(who.size * 4.4, contentWidth + 18)
        color: who.ink
        font: picked.font
        selectionColor: who.look.accent; selectedTextColor: who.look.onAccent
        inputMethodHints: Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
        activeFocusOnTab: true
        Accessible.name: "User name"
        KeyNavigation.tab: who.login.secret
        onAccepted: who.login.secret.forceActiveFocus()
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 2; color: who.look.accent }
    }
}
