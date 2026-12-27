/*
    nullos lock screen: the login screen's styles, unlocking through Plasma's screen locker.
    install.sh copies the login theme (styles, pictures, Palette.js) next to this file in each
    nullos Plasma theme's contents/lockscreen; nullos-login-look writes Choice.js (look, style,
    computer name) so it matches the login screen.
    It stands in for SDDM's sddm, keyboard and config with the same names, so the styles work
    unchanged, and only has one person: the one who locked.
    SPDX-License-Identifier: GPL-3.0-only

    From the screen locker: authenticator, kscreenlocker_userName, kscreenlocker_userImage
*/
import QtQuick
import "Palette.js" as Palette
import "Choice.js" as Choice

Rectangle {
    id: root
    width: 1920
    height: 1080

    // what the styles ask SDDM for
    QtObject { id: config; readonly property string look: Choice.look; readonly property string style: Choice.style }
    QtObject { id: sddm; readonly property string hostName: Choice.host; readonly property bool canSuspend: false; readonly property bool canReboot: false; readonly property bool canPowerOff: false }
    QtObject { id: keyboard; property bool capsLock: false; property var layouts: []; property int currentLayout: 0 }

    readonly property string mode: Palette.modes[config.look] ? config.look : "dark"
    readonly property var look: Palette.modes[mode]
    readonly property string style: ["horizon", "arcade", "city", "holo", "plain", "card", "side"].includes(config.style) ? config.style : "horizon"
    color: look.bg

    readonly property string me: typeof kscreenlocker_userName === "string" && kscreenlocker_userName !== "" ? kscreenlocker_userName : "you"
    property string user: me
    readonly property bool typedUser: false
    property int session: 0
    readonly property string sessionName: ""
    property bool busy: false
    property bool leaving: false
    property bool showing: false
    property string note: ""
    property bool bad: false
    readonly property string line: note !== "" ? note : keyboard.capsLock ? "Caps Lock is on" : ""
    signal failed()

    property var secret: null
    property var nameInput: null
    property var whoItem: null

    readonly property var people: [{ text: me, value: me, face: typeof kscreenlocker_userImage === "string" ? kscreenlocker_userImage : "" }]
    readonly property var sessions: []
    readonly property var open: []

    function signIn() {
        if (busy || leaving) return;
        if (!secret || secret.length === 0) { if (secret) secret.forceActiveFocus(); return; }
        busy = true; bad = false; note = "checking";
        authenticator.respond(secret.text);
    }
    function faceOf(name) {
        const f = people[0].face;
        return f && !String(f).endsWith("faces/.face.icon") ? String(f) : "";
    }
    function edited() { bad = false; note = ""; }
    function choosePerson() { }                 // only the person who locked can unlock
    function choose(entries, item, done) { }

    Connections {
        target: authenticator
        ignoreUnknownSignals: true
        function onFailed(kind) {
            if (kind !== undefined && kind !== 0) return;      // a fingerprint reader giving up, not the password
            root.busy = false; root.bad = true; root.showing = false;
            root.note = "That didn't work. Check the password and try again.";
            if (root.secret) { root.secret.clear(); root.secret.forceActiveFocus(); }
            root.failed();
            again.restart();
        }
        function onSucceeded() { root.note = ""; root.leaving = true; Qt.quit(); }
        // Plasma 6 names (properties), and the older signals
        function onInfoMessageChanged() { if (authenticator.infoMessage) root.note = authenticator.infoMessage; }
        function onErrorMessageChanged() { if (authenticator.errorMessage) root.note = authenticator.errorMessage; }
        function onInfoMessage(msg) { root.note = msg; }
        function onErrorMessage(msg) { root.note = msg; }
    }
    // after a wrong password, ask the system to listen again
    Timer { id: again; interval: 1500; onTriggered: authenticator.startAuthenticating() }
    Timer { interval: 30000; running: root.busy && !root.leaving; onTriggered: { root.busy = false; root.note = "No answer. Try again."; authenticator.startAuthenticating(); } }
    Component.onCompleted: authenticator.startAuthenticating()

    Loader {
        id: styleLoader
        anchors.fill: parent
        Component.onCompleted: setSource(root.style + "/Login.qml", { login: root })
        onStatusChanged: if (status === Loader.Error && !String(source).endsWith("horizon/Login.qml")) setSource("horizon/Login.qml", { login: root })
    }

    // the corners: the clock, as on the login screen (no power buttons while locked)
    Item {
        id: edges
        readonly property real u: Math.max(0.68, Math.min(root.width / 1920, root.height / 1080))
        readonly property bool bare: styleLoader.item ? styleLoader.item.ownClock === true : false
        readonly property var look: styleLoader.item && styleLoader.item.edgeLook ? styleLoader.item.edgeLook : root.look
        readonly property string family: styleLoader.item && styleLoader.item.edgeFamily ? styleLoader.item.edgeFamily : "Null Mono"
        width: root.width / u
        height: root.height / u
        scale: u
        transformOrigin: Item.TopLeft
        opacity: root.leaving ? 0 : 1
        Clock { x: 48; y: 36; look: edges.look; family: edges.family; visible: !edges.bare }
    }
}
