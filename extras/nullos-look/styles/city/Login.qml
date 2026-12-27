// City: you sign in on the rooftop sign. A right password turns the power on.
import QtQuick
import ".."
Item {
    id: top
    property var login
    property real power: login.leaving ? 0.3 : 0.16
    Behavior on power { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
    Connections { target: top.login; function onFailed() { outage.restart(); } }
    // a wrong one trips the breaker for a moment
    SequentialAnimation {
        id: outage
        PropertyAction { target: view; property: "cut"; value: true }
        PauseAnimation { duration: 260 }
        PropertyAction { target: view; property: "cut"; value: false }
        PauseAnimation { duration: 160 }
        PropertyAction { target: view; property: "cut"; value: true }
        PauseAnimation { duration: 420 }
        PropertyAction { target: view; property: "cut"; value: false }
    }
    City {
        id: view
        property bool cut: false
        anchors.centerIn: parent
        scale: Math.max(top.width / 1920, top.height / 1080)
        mode: top.login.mode; look: top.login.look
        power: cut ? 0 : top.power
        board.border.color: top.login.bad ? look.bad : look.accent
        Item {
            anchors.fill: parent
            opacity: top.login.leaving ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 260 } }
            Text { x: 48; y: 36; text: sddm.hostName.toUpperCase(); color: view.look.quiet; font.family: "Silkscreen"; font.pixelSize: 24; font.letterSpacing: 4; textFormat: Text.PlainText }
            Who { id: who; login: top.login; x: 48; y: 78; size: 56 }
            Secret { id: field; login: top.login; x: 48; y: 176; width: 430; size: 36 }
            ShowEnter { login: top.login; x: 492; y: 186 }
            Rectangle { x: 48; y: 232; width: 604; height: 2; color: view.board.border.color }
            Note { login: top.login; x: 48; y: 254; width: 604; font.pixelSize: 20 }
        }
    }
}
