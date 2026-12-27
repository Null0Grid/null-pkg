// The password line, the same in every style. The core reads it; styles only place it.
import QtQuick
Item {
    id: secret
    property var login
    property var look: login.look
    property int size: 32
    property string family: "Null Mono"
    property color ink: look.ink
    property string dot: "•"
    property string hint: "password"
    property bool centred: false
    property bool thin: false               // a line for a cursor, not a block
    property int gap: 0                     // between the dots
    readonly property int count: input.length
    implicitHeight: hintText.implicitHeight
    TextInput {
        id: input
        anchors.fill: parent
        clip: true
        color: secret.ink
        font.family: secret.family; font.pixelSize: secret.size; font.letterSpacing: secret.gap
        horizontalAlignment: secret.centred ? TextInput.AlignHCenter : TextInput.AlignLeft
        echoMode: secret.login.showing ? TextInput.Normal : TextInput.Password
        passwordCharacter: secret.dot
        passwordMaskDelay: 0
        readOnly: secret.login.busy
        selectionColor: secret.look.accent; selectedTextColor: secret.look.onAccent
        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
        activeFocusOnTab: true
        Accessible.name: "Password for " + secret.login.user
        KeyNavigation.backtab: secret.login.typedUser ? secret.login.nameInput : secret.login.whoItem ? secret.login.whoItem.children[0] : null
        onAccepted: secret.login.signIn()
        onTextEdited: secret.login.edited()
        Keys.onUpPressed: secret.login.choosePerson()
        cursorDelegate: Rectangle {
            width: secret.thin ? 2 : Math.round(secret.size * 0.53)
            color: secret.look.accent
            visible: input.activeFocus && !secret.login.busy && blink.on
            Timer { id: blink; property bool on: true; interval: 530; repeat: true; running: input.activeFocus; onTriggered: on = !on }
        }
        Component.onCompleted: { secret.login.secret = input; forceActiveFocus(); }
    }
    Text {
        id: hintText
        visible: input.length === 0 && secret.login.note === ""
        anchors.horizontalCenter: secret.centred ? parent.horizontalCenter : undefined
        x: secret.centred ? 0 : secret.thin ? 3 : secret.size
        text: secret.hint
        color: secret.look.quiet
        font: input.font
    }
}
