// Side: a panel on the left, the wallpaper on the right
import QtQuick
import ".."
Item {
    id: top
    property var login
    readonly property bool ownClock: true
    readonly property bool powerInPanel: true
    readonly property string edgeFamily: "Space Grotesk"
    property var look: login.look
    readonly property real u: Math.max(0.68, Math.min(width / 1920, height / 1080))
    readonly property real side: width > height ? 600 * u : width
    Clock { id: clock; visible: false; look: top.look }
    Item {
        x: top.side; width: top.width - x; height: top.height; clip: true
        Image { anchors.fill: parent; source: "../" + top.login.mode + "/scene.jpg"; fillMode: Image.PreserveAspectCrop }
    }
    Rectangle {
        width: top.side; height: top.height; color: top.look.panel
        Rectangle { anchors.right: parent.right; width: top.login.mode === "white" ? 2 : 1; height: parent.height; color: top.login.mode === "white" ? "#000000" : top.look.quiet; opacity: top.login.mode === "white" ? 1 : 0.3 }
        Item {
            anchors.centerIn: parent
            width: 360; height: 560; scale: top.u
            opacity: top.login.leaving ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 260 } }
            Text { text: clock.time; color: top.look.ink; font.family: "Space Grotesk"; font.pixelSize: 72 }
            Text { y: 92; text: Qt.formatDate(clock.now, "dddd, d MMMM"); color: top.look.quiet; font.family: "Space Grotesk"; font.pixelSize: 20 }
            Who { login: top.login; y: 224; size: 32; family: "Space Grotesk" }
            Box { login: top.login; y: 286 }
            SignIn { login: top.login; y: 350 }
            Note { login: top.login; y: 420; width: 360; wrapMode: Text.WordWrap; font.family: "Space Grotesk"; font.pixelSize: 17 }
        }
    }
}
