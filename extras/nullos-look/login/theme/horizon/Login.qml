// Horizon: the nullos prompt on the wallpaper's horizon. A right password folds the line to the
// middle, where the splash starts drawing it; a wrong one tears the mark.
import QtQuick
import ".."

Item {
    id: horizon
    property var login
    readonly property var place: login.mode === "dark" ? { markX: 700, markY: 199, markS: 520, formY: 760, rest: 0.45, line: 3 }
                                                       : { markX: 760, markY: 419, markS: 400, formY: 800, rest: login.mode === "white" ? 1 : 0.45, line: 4 }
    readonly property string pics: "../" + login.mode + "/"
    Connections { target: horizon.login; function onFailed() { glitch.kick(8); } }
    Component.onCompleted: glitch.kick(8)
    Timer {
        id: glitch
        property int left: 0
        property var shift: [0, 0, 0, 0, 0, 0]
        property real split: 0
        function kick(ticks) { left = ticks; start(); }
        interval: 50; repeat: true
        onTriggered: {
            left--;
            if (left <= 0) { shift = [0, 0, 0, 0, 0, 0]; split = 0; stop(); return; }
            const reach = Math.min(1, left / 6) * 40 + 8;
            shift = shift.map(() => Math.random() < 0.5 ? 0 : Math.round((Math.random() * 2 - 1) * reach));
            split = Math.round(4 + Math.random() * reach * 0.3);
        }
    }
    Item {
        id: art
        width: 1920; height: 1080
        anchors.centerIn: parent
        scale: Math.max(horizon.width / width, horizon.height / height)
        readonly property real shown: Math.min(width, horizon.width / scale)
        Image { source: horizon.pics + "back.jpg"; anchors.fill: parent }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 669.5 - height / 2
            height: horizon.place.line
            color: horizon.login.bad ? horizon.login.look.bad : horizon.login.look.frame
            opacity: horizon.login.leaving || horizon.login.busy ? 1 : horizon.place.rest
            width: horizon.login.leaving ? art.shown * 0.06 : art.shown
            Behavior on width { NumberAnimation { duration: 420; easing.type: Easing.InOutCubic } }
            Behavior on opacity { NumberAnimation { duration: 200 } }
        }
        Item {
            id: mark
            x: horizon.place.markX; y: horizon.place.markY
            width: horizon.place.markS; height: width
            Repeater {
                model: 6
                Item {
                    id: slice
                    required property int index
                    x: -100; y: index * height
                    width: mark.width + 200; height: mark.height / 6
                    clip: true
                    Image { source: horizon.pics + "mark-a.png"; visible: glitch.split > 0; x: 100 + glitch.shift[slice.index] - glitch.split; y: -slice.y }
                    Image { source: horizon.pics + "mark-b.png"; visible: glitch.split > 0; x: 100 + glitch.shift[slice.index] + glitch.split; y: -slice.y }
                    Image { source: horizon.pics + "mark.png"; x: 100 + glitch.shift[slice.index]; y: -slice.y }
                }
            }
        }
        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            y: horizon.place.formY
            width: top.width
            opacity: horizon.login.leaving ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 260 } }
            Row {
                id: top
                Frame { text: "┌──(" }
                Who { login: horizon.login }
                Frame { text: "\ue900" }
                Frame { text: sddm.hostName; color: horizon.login.look.ink; font.bold: true }
                Frame { text: ")-[" }
                Frame { text: "sign in"; color: horizon.login.look.ink }
                Frame { text: "]" }
            }
            Frame { id: lead; y: 48; text: "└─$ " }
            Secret { x: lead.width; y: 48; width: 440; login: horizon.login }
            ShowEnter { x: lead.width + 440; y: 53; login: horizon.login }
            Note { x: lead.width; y: 108; login: horizon.login }
        }
    }
    component Frame: Text { color: horizon.login.look.frame; font.family: "Null Mono"; font.pixelSize: 32; textFormat: Text.PlainText }
}
