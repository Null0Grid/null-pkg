// What went wrong, or what is going on
import QtQuick
Text {
    property var login
    text: login.line
    textFormat: Text.PlainText
    color: login.bad ? login.look.bad : login.look.quiet
    font.family: "Null Mono"; font.pixelSize: 24
    Accessible.role: Accessible.AlertMessage
    Accessible.name: text
}
