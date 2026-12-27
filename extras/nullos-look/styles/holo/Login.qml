// Holo: a heads-up display. Each key you press lights a lamp and turns the rings a notch; the
// right password lines them up and drives the bolts home, which completes the Null mark.
import QtQuick
import ".."
Item {
    id: top
    property var login
    readonly property bool wide: width > height
    Connections { target: top.login; function onFailed() { shake.restart(); } }
    SequentialAnimation {
        id: shake
        loops: 3
        NumberAnimation { target: view; property: "jolt"; to: 14; duration: 50 }
        NumberAnimation { target: view; property: "jolt"; to: -14; duration: 80 }
        NumberAnimation { target: view; property: "jolt"; to: 0; duration: 50 }
    }
    Rings {
        id: view
        property real jolt: 0
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: jolt * scale
        scale: Math.max(top.width / 1920, top.height / 1080)
        mode: top.login.mode; look: top.login.look
        spin: field.count * 11
        Behavior on spin { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        lamps: top.login.leaving ? 60 : Math.min(60, field.count * 3)
        lamp: top.login.bad ? look.bad : look.accent
        align: top.login.leaving ? 1 : 0
        bolted: top.login.leaving ? 1 : 0
        Behavior on align { NumberAnimation { duration: 600; easing.type: Easing.InOutCubic } }
        Behavior on bolted { SequentialAnimation { PauseAnimation { duration: 350 } NumberAnimation { duration: 400; easing.type: Easing.OutCubic } } }
        Item {
            anchors.fill: parent
            opacity: top.login.leaving ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 240 } }
            Text { anchors.horizontalCenter: parent.horizontalCenter; y: 340; text: "identify"; color: view.look.quiet; font.family: "Null Mono"; font.pixelSize: 22 }
            Who { login: top.login; x: 960 - width / 2; y: 374; size: 48 }
            Secret { id: field; login: top.login; x: 760; y: 470; width: 400; size: 34; centred: true }
            Rectangle { x: 780; y: 524; width: 360; height: 2; color: top.login.bad ? view.look.bad : view.look.frame }
            ShowEnter { login: top.login; x: 960 - width / 2; y: 546 }
            Note { login: top.login; anchors.horizontalCenter: parent.horizontalCenter; y: 912 }
            Readout { visible: top.wide; x: 130; y: 340; look: view.look
                rows: [["system", sddm.hostName], ["session", top.login.sessionName], ["accounts", String(top.login.people.length)]] }
            Readout { visible: top.wide; x: 1410; y: 340; look: view.look; flip: true
                rows: [["access", top.login.bad ? "denied" : top.login.busy ? "checking" : "locked", top.login.bad ? view.look.bad : view.look.accent],
                       ["caps lock", keyboard.capsLock ? "on" : "off"]] }
        }
    }
}
