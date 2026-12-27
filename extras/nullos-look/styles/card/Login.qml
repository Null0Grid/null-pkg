// Card: a sign-in box in the middle
import QtQuick
import ".."
Item {
    id: card
    property var login
    readonly property string edgeFamily: "Space Grotesk"
    property var look: login.look
    Image { anchors.fill: parent; source: "../" + card.login.mode + "/back.jpg"; fillMode: Image.PreserveAspectCrop }
    Rectangle {
        anchors.centerIn: parent
        width: 480; height: 424; radius: 10
        scale: Math.max(0.68, Math.min(card.width / 1920, card.height / 1080))
        color: card.look.panel
        border.width: card.login.mode === "white" ? 2 : 1
        border.color: card.login.mode === "dark" ? "#2a3148" : card.login.mode === "color" ? "#a5c9e4" : "#000000"
        Item {
            anchors.fill: parent
            opacity: card.login.leaving ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 260 } }
            Label { x: 60; y: 44; text: "Sign in to " + sddm.hostName; color: card.look.ink; font.pixelSize: 28; font.weight: Font.DemiBold }
            Label { x: 60; y: 108; text: "User" }
            Who { login: card.login; x: 60; y: 132; size: 24; family: "Space Grotesk" }
            Label { x: 60; y: 186; text: "Password" }
            Box { login: card.login; x: 60; y: 214; field.hint: "" }
            SignIn { login: card.login; x: 60; y: 284 }
            Note { login: card.login; x: 60; y: 352; width: 360; wrapMode: Text.WordWrap; font.family: "Space Grotesk"; font.pixelSize: 17 }
        }
    }
    component Label: Text { color: card.look.quiet; font.family: "Space Grotesk"; font.pixelSize: 17; textFormat: Text.PlainText }
}
