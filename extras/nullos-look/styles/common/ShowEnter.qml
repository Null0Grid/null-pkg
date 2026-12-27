// "show" and "enter", once something is typed
import QtQuick
Row {
    id: row
    property var login
    property var look: login.look
    property string family: "Null Mono"
    property int size: 24
    spacing: 20
    opacity: login.secret && login.secret.length > 0 ? 1 : 0
    enabled: opacity > 0
    Word { look: row.look; font.family: row.family; font.pixelSize: row.size; text: row.login.showing ? "hide" : "show"; visible: row.enabled
           onPressed: { row.login.showing = !row.login.showing; row.login.secret.forceActiveFocus(); } }
    Word { look: row.look; font.family: row.family; font.pixelSize: row.size; text: "enter"; color: row.look.accent; visible: row.enabled
           Accessible.name: "Sign in"; onPressed: row.login.signIn() }
}
