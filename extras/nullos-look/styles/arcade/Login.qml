// Arcade: the boot menu's cabinet, and you are player one
import QtQuick
import ".."
Item {
    id: top
    property var login
    readonly property bool ownClock: true
    readonly property bool powerInMiddle: true
    readonly property var edgeLook: login.look
    readonly property var crt: cab.crt
    Clock { id: clock; visible: false; look: top.crt }
    Cabinet {
        id: cab
        anchors.centerIn: parent
        scale: top.width > top.height ? Math.max(top.width / 1920, top.height / 1080) : top.width / 1400
        mode: top.login.mode
        Item {
            anchors.fill: parent
            opacity: top.login.leaving ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 200 } }
            Column { x: 70; y: 50; spacing: 6
                Pix { text: "1UP"; color: top.crt.second }
                Who { login: top.login; look: top.crt; ink: top.crt.ink; size: 34 } }
            Column { anchors.horizontalCenter: parent.horizontalCenter; y: 50; spacing: 6
                Pix { text: "TIME"; color: top.crt.second; anchors.horizontalCenter: parent.horizontalCenter }
                Text { text: clock.time; color: top.crt.ink; font.family: "Null Mono"; font.pixelSize: 34; font.bold: true; anchors.horizontalCenter: parent.horizontalCenter } }
            Column { x: 1130 - width; y: 50; spacing: 6
                Pix { text: "DATE"; color: top.crt.second; anchors.right: parent.right }
                Text { text: Qt.formatDate(clock.now, "d MMM"); color: top.crt.ink; font.family: "Null Mono"; font.pixelSize: 34; font.bold: true; anchors.right: parent.right } }
            Pix {
                anchors.horizontalCenter: parent.horizontalCenter; y: 270
                font.pixelSize: 48; font.letterSpacing: 6
                text: top.login.bad ? "TRY AGAIN" : top.login.busy ? "READY?" : field.count > 0 ? "PRESS ENTER TO START" : "INSERT PASSWORD"
                color: top.login.bad ? top.crt.bad : top.crt.ok
                Timer { id: beat; property bool on: true; interval: 600; repeat: true; running: true; onTriggered: on = !on }
                opacity: beat.on || top.login.busy || top.login.bad ? 1 : 0
            }
            Secret { id: field; login: top.login; look: top.crt; ink: top.crt.ink; anchors.horizontalCenter: parent.horizontalCenter; y: 380; width: 640; size: 44; dot: "\u25a0"; centred: true; hint: ""; gap: 10 }
            Row { anchors.horizontalCenter: parent.horizontalCenter; y: 446; spacing: 12; Repeater { model: 16; Rectangle { width: 28; height: 6; color: top.crt ? top.crt.accent : "white" } } }
            Text { anchors.horizontalCenter: parent.horizontalCenter; y: 478; text: top.login.line; textFormat: Text.PlainText; color: top.login.bad ? top.crt.bad : top.crt.quiet; font.family: "Null Mono"; font.pixelSize: 24
                   Accessible.role: Accessible.AlertMessage; Accessible.name: text }
            ShowEnter { login: top.login; look: top.crt; x: 900; y: 392 }
        }
    }
}
