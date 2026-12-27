/*
    nullos login screen (SDDM): the part every style shares. It talks to SDDM, keeps who is
    signing in, and shows the lists. What it looks like is the style's Login.qml:
    horizon (default), arcade, city, holo, plain, card or side. If a style can't load, horizon takes over.
    SPDX-License-Identifier: GPL-3.0-only

    From SDDM: sddm, userModel, sessionModel, keyboard, config
*/
import QtQuick
import "Palette.js" as Palette

Rectangle {
    id: root
    width: 1920
    height: 1080

    readonly property string mode: Palette.modes[config.look] ? config.look : "dark"
    readonly property var look: Palette.modes[mode]
    readonly property string style: ["horizon", "arcade", "city", "holo", "plain", "card", "side"].includes(config.style) ? config.style : "horizon"
    color: look.bg

    property string user: userModel.lastUser
    property bool typedUser: false      // "someone else": the name is typed, not picked
    property int session: Math.max(0, sessionModel.lastIndex)
    readonly property string sessionName: sessions[session] ? sessions[session].text : ""
    property bool busy: false
    property bool leaving: false        // signed in; the splash is next
    property bool showing: false        // password in plain sight
    property string note: ""
    property bool bad: false
    readonly property string line: note !== "" ? note : keyboard.capsLock ? "Caps Lock is on" : ""
    signal failed()

    // set by the style's Secret and Who
    property var secret: null
    property var nameInput: null
    property var whoItem: null

    // The models only hand out their roles to delegates, so read them into plain lists
    property var people: []
    property var sessions: []
    property var open: []      // accounts without a password
    Instantiator {
        model: userModel
        delegate: QtObject { required property string name; required property string realName; required property bool needsPassword; required property string icon }
        onObjectAdded: (i, o) => { if (!o.needsPassword) root.open = root.open.concat([o.name]);
                                   root.people = root.people.concat([{ text: o.realName && o.realName !== o.name ? o.name + "  " + o.realName : o.name, value: o.name, face: o.icon }]);
                                   if (root.user === "") root.user = o.name; }
    }
    Instantiator {
        model: sessionModel
        delegate: QtObject { required property string name }
        onObjectAdded: (i, o) => root.sessions = root.sessions.concat([{ text: o.name, value: i }])
    }

    function signIn() {
        if (busy || leaving) return;
        if (typedUser) user = nameInput.text.trim();
        if (user === "") { nameInput.forceActiveFocus(); return; }
        // an empty line is a stray Enter, not a try that counts against the account
        if (secret.length === 0 && !open.includes(user)) { secret.forceActiveFocus(); return; }
        busy = true; bad = false; note = "checking";
        sddm.login(user, secret.text, session);
    }
    // someone's account picture, or "" when they only have SDDM's stand-in
    function faceOf(name) {
        const p = people.find(p => p.value === name);
        return p && p.face && !p.face.endsWith("faces/.face.icon") ? p.face : "";
    }
    function edited() { bad = false; note = ""; }
    function choosePerson() {
        choose(people.concat([{ text: "someone else", value: "" }]), whoItem, value => {
            typedUser = value === "";
            note = ""; bad = false; secret.clear();
            if (typedUser) { nameInput.clear(); nameInput.forceActiveFocus(); }
            else { user = value; secret.forceActiveFocus(); }
        });
    }
    // A list next to an item: above it, or below when there is no room
    function choose(entries, item, done) {
        pick.entries = entries; pick.done = done;
        const p = item.mapToItem(root, 0, 0), q = item.mapToItem(root, 0, item.height), h = pick.height * pick.scale;
        pick.x = Math.max(8, Math.min(p.x, root.width - pick.width * pick.scale - 8));
        pick.y = p.y - h - 8 > 8 ? p.y - h - 8 : q.y + 8;
        pick.open(secret);
    }
    Connections {
        target: sddm
        function onLoginFailed() {
            root.busy = false; root.bad = true; root.showing = false;
            root.note = "That didn't work. Check the password and try again.";
            root.secret.clear(); root.secret.forceActiveFocus();
            root.failed();
        }
        function onLoginSucceeded() { root.note = ""; root.leaving = true; }
        function onInformationMessage(message) { root.note = message; }
    }
    // Never leave the form locked if no answer comes back
    Timer { interval: 30000; running: root.busy && !root.leaving; onTriggered: { root.busy = false; root.note = "No answer from the login service. Try again."; } }

    Loader {
        id: styleLoader
        anchors.fill: parent
        Component.onCompleted: setSource(root.style + "/Login.qml", { login: root })
        onStatusChanged: if (status === Loader.Error && !String(source).endsWith("horizon/Login.qml")) setSource("horizon/Login.qml", { login: root })
    }

    // Corners: the same in every style, on the screen's edges whatever its shape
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
        Behavior on opacity { NumberAnimation { duration: 260 } }
        Clock { x: 48; y: 36; look: edges.look; family: edges.family; visible: !edges.bare }
        Row {
            anchors { left: parent.left; bottom: parent.bottom; margins: 48; bottomMargin: styleLoader.item && styleLoader.item.powerInPanel === true ? 84 : 36 }
            spacing: 40
            Word {
                id: sessionWord
                look: edges.look; font.family: edges.family
                visible: root.sessions.length > 1
                text: root.sessionName
                Accessible.name: "Session: " + text + ". Change"
                onPressed: root.choose(root.sessions, sessionWord, value => { root.session = value; })
            }
            Word {
                look: edges.look; font.family: edges.family
                visible: !!keyboard.layouts && keyboard.layouts.length > 1
                text: visible ? keyboard.layouts[keyboard.currentLayout].longName : ""
                Accessible.name: "Keyboard: " + text + ". Next layout"
                onPressed: { keyboard.currentLayout = (keyboard.currentLayout + 1) % keyboard.layouts.length; root.secret.forceActiveFocus(); }
            }
        }
        Row {
            readonly property bool middle: styleLoader.item ? styleLoader.item.powerInMiddle === true : false
            readonly property bool panel: styleLoader.item ? styleLoader.item.powerInPanel === true && root.width > root.height : false
            x: panel ? 300 - width / 2 : middle ? (parent.width - width) / 2 : parent.width - width - 48
            anchors { bottom: parent.bottom; bottomMargin: 36 }
            spacing: 40
            Word { look: edges.look; font.family: edges.family; text: "sleep"; visible: sddm.canSuspend; onPressed: sddm.suspend() }
            Word { look: edges.look; font.family: edges.family; text: "restart"; visible: sddm.canReboot; onPressed: sddm.reboot() }
            Word { look: edges.look; font.family: edges.family; text: "shut down"; visible: sddm.canPowerOff; onPressed: sddm.powerOff() }
        }
    }
    Pick {
        id: pick
        property var done: null
        look: root.look
        scale: edges.u
        transformOrigin: Item.TopLeft
        onChosen: value => done(value)
    }
}
