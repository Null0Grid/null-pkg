// Plain: your picture, your name, a password box
import QtQuick
import ".."
Item {
    id: top
    property var login
    readonly property bool ownClock: true
    readonly property string edgeFamily: "Space Grotesk"
    property var look: login.look
    readonly property string face: login.faceOf(login.user)
    Clock { id: clock; visible: false; look: top.look }
    Rectangle { anchors.fill: parent; color: top.look.bg }
    Item {
        anchors.centerIn: parent
        width: 1920; height: 1080
        scale: Math.max(0.68, Math.min(top.width / 1920, top.height / 1080))
        opacity: top.login.leaving ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 260 } }
        Text { anchors.horizontalCenter: parent.horizontalCenter; y: 150; text: clock.time; color: top.look.ink; font.family: "Space Grotesk"; font.pixelSize: 88 }
        Text { anchors.horizontalCenter: parent.horizontalCenter; y: 258; text: Qt.formatDate(clock.now, "dddd, d MMMM"); color: top.look.quiet; font.family: "Space Grotesk"; font.pixelSize: 24 }
        Rectangle {
            id: disc
            anchors.horizontalCenter: parent.horizontalCenter; y: 400
            width: 132; height: 132; radius: 66; color: top.look.accent
            Text { anchors.centerIn: parent; visible: photo.status !== Image.Ready; text: top.login.user.charAt(0).toUpperCase(); color: top.look.onAccent; font.family: "Space Grotesk"; font.pixelSize: 64; font.weight: Font.Medium }
            Item {   // the picture, rounded by a ring in the background's color
                anchors.fill: parent; clip: true; visible: photo.status === Image.Ready
                Image { id: photo; anchors.fill: parent; source: top.face; sourceSize: Qt.size(264, 264); fillMode: Image.PreserveAspectCrop; asynchronous: true }
                Rectangle { anchors.centerIn: parent; width: 192; height: 192; radius: 96; color: "transparent"; border.width: 30; border.color: top.look.bg }
            }
        }
        Who { login: top.login; x: 960 - width / 2; y: 556; size: 30; family: "Space Grotesk" }
        Box { login: top.login; x: 780; y: 622 }
        SignIn { login: top.login; x: 780; y: 686 }
        Note { login: top.login; anchors.horizontalCenter: parent.horizontalCenter; y: 756; font.family: "Space Grotesk"; font.pixelSize: 19 }
    }
}
