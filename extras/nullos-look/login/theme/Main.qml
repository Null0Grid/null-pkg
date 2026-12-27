/*
    nullos login screen (SDDM). The nullos prompt is the form:

        ┌──(admin<mark>nullos)-[sign in]
        └─$ ••••••••

    It shares its horizon, mark and pictures with the splash that follows (../../splash), so
    signing in runs straight into it. A right password folds the line to the middle, which is
    where the splash starts drawing it; a wrong one tears the mark.
    SPDX-License-Identifier: GPL-3.0-only

    From SDDM: sddm, userModel, sessionModel, keyboard, config
*/
import QtQuick

Rectangle {
    id: root
    width: 1920
    height: 1080

    readonly property var looks: ({
        dark:  { ink: "#e8ecf5", quiet: "#8b92a8", accent: "#00e5ff", onAccent: "#0a0a0f", frame: "#00e5ff", bad: "#ff2e88", panel: "#0c0e16", line: "#00e5ff",
                 backdrop: "#0a0a0f", markX: 700, markY: 199, markS: 520, formY: 760, rest: 0.45 },
        color: { ink: "#1d2b3a", quiet: "#34485c", accent: "#1f6fa8", onAccent: "#ffffff", frame: "#2a85c6", bad: "#b3265e", panel: "#ffffff", line: "#2a85c6",
                 backdrop: "#c8e6fa", markX: 760, markY: 419, markS: 400, formY: 800, rest: 0.45 },
        white: { ink: "#000000", quiet: "#000000", accent: "#000000", onAccent: "#ffffff", frame: "#000000", bad: "#000000", panel: "#ffffff", line: "#000000",
                 backdrop: "#ffffff", markX: 760, markY: 419, markS: 400, formY: 800, rest: 1 }
    })
    readonly property string mode: looks[config.look] ? config.look : "dark"
    readonly property var look: looks[mode]
    color: look.backdrop

    property string user: userModel.lastUser
    property bool typedUser: false      // "someone else": the name is typed, not picked
    property int session: Math.max(0, sessionModel.lastIndex)
    property bool busy: false
    property bool leaving: false
    property string note: ""
    property bool bad: false

    // The models only hand out their roles to delegates, so read them into plain lists
    property var people: []
    property var sessions: []
    property var open: []      // accounts without a password
    Instantiator {
        model: userModel
        delegate: QtObject { required property string name; required property string realName; required property bool needsPassword }
        onObjectAdded: (i, o) => { if (!o.needsPassword) root.open = root.open.concat([o.name]);
                                   root.people = root.people.concat([{ text: o.realName && o.realName !== o.name ? o.name + "  " + o.realName : o.name, value: o.name }]);
                                   if (root.user === "") root.user = o.name; }
    }
    Instantiator {
        model: sessionModel
        delegate: QtObject { required property string name }
        onObjectAdded: (i, o) => root.sessions = root.sessions.concat([{ text: o.name, value: i }])
    }

    function signIn() {
        if (busy) return;
        if (typedUser) user = nameField.text.trim();
        if (user === "") { nameField.forceActiveFocus(); return; }
        // an empty line is a stray Enter, not a try that counts against the account
        if (password.length === 0 && !open.includes(user)) { password.forceActiveFocus(); return; }
        busy = true; bad = false; note = "checking";
        sddm.login(user, password.text, session);
    }
    Connections {
        target: sddm
        function onLoginFailed() {
            root.busy = false; root.bad = true;
            root.note = "That didn't work. Check the password and try again.";
            password.clear(); password.forceActiveFocus();
            glitch.kick(8);
        }
        function onLoginSucceeded() { root.note = ""; root.leaving = true; }
        function onInformationMessage(message) { root.note = message; }
    }
    // Never leave the form locked if no answer comes back
    Timer { interval: 30000; running: root.busy && !root.leaving; onTriggered: { root.busy = false; root.note = "No answer from the login service. Try again."; } }
    Component.onCompleted: { glitch.kick(8); (typedUser ? nameField : password).forceActiveFocus(); }

    Timer {
        id: glitch
        property int left: 0
        property var shift: [0, 0, 0, 0, 0, 0]
        property real split: 0
        function kick(ticks) { left = ticks; start(); }
        interval: 50
        repeat: true
        onTriggered: {
            left--;
            if (left <= 0) { shift = [0, 0, 0, 0, 0, 0]; split = 0; stop(); return; }
            const reach = Math.min(1, left / 6) * 40 + 8;
            shift = shift.map(() => Math.random() < 0.5 ? 0 : Math.round((Math.random() * 2 - 1) * reach));
            split = Math.round(4 + Math.random() * reach * 0.3);
        }
    }

    // Same frame as the splash: 1920 x 1080, covering the screen like the wallpaper
    Item {
        id: art
        width: 1920
        height: 1080
        anchors.centerIn: parent
        scale: Math.max(root.width / width, root.height / height)
        readonly property real shown: Math.min(width, root.width / scale)

        Image { source: root.mode + "/back.jpg"; anchors.fill: parent }

        Rectangle {   // the horizon; bright once you are in
            anchors.horizontalCenter: parent.horizontalCenter
            y: 669.5 - height / 2
            height: root.mode === "dark" ? 3 : 4
            color: root.bad ? root.look.bad : root.look.line
            opacity: root.leaving || root.busy ? 1 : root.look.rest
            width: root.leaving ? art.shown * 0.06 : art.shown
            Behavior on width { NumberAnimation { duration: 420; easing.type: Easing.InOutCubic } }
            Behavior on opacity { NumberAnimation { duration: 200 } }
        }

        Item {
            id: mark
            x: root.look.markX; y: root.look.markY
            width: root.look.markS; height: root.look.markS
            Repeater {
                model: 6
                Item {
                    id: slice
                    required property int index
                    x: -100; y: index * height
                    width: mark.width + 200; height: mark.height / 6
                    clip: true
                    Image { source: root.mode + "/mark-a.png"; visible: glitch.split > 0; x: 100 + glitch.shift[slice.index] - glitch.split; y: -slice.y }
                    Image { source: root.mode + "/mark-b.png"; visible: glitch.split > 0; x: 100 + glitch.shift[slice.index] + glitch.split; y: -slice.y }
                    Image { source: root.mode + "/mark.png"; x: 100 + glitch.shift[slice.index]; y: -slice.y }
                }
            }
        }

        // The prompt
        Item {
            id: form
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.look.formY
            width: top.width
            opacity: root.leaving ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 260 } }

            Row {
                id: top
                Frame { text: "┌──(" }
                Word {
                    id: who
                    look: root.look
                    visible: !root.typedUser
                    text: root.user
                    font.pixelSize: 32
                    font.bold: true
                    color: lit ? root.look.accent : root.look.ink
                    Accessible.name: "Signing in as " + root.user + ". Change user"
                    KeyNavigation.tab: password
                    onPressed: userPick.open(password)
                }
                TextInput {
                    id: nameField
                    visible: root.typedUser
                    width: Math.max(140, contentWidth + 18)
                    color: root.look.ink
                    font.family: "Null Mono"; font.pixelSize: 32; font.bold: true
                    selectionColor: root.look.accent; selectedTextColor: root.look.onAccent
                    inputMethodHints: Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
                    Accessible.name: "User name"
                    activeFocusOnTab: true
                    KeyNavigation.tab: password
                    onAccepted: password.forceActiveFocus()
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 2; color: root.look.accent }
                }
                Frame { text: "\ue900" }
                Frame { text: sddm.hostName; color: root.look.ink; font.bold: true }
                Frame { text: ")-[" }
                Frame { text: "sign in"; color: root.look.ink }
                Frame { text: "]" }
            }
            Row {
                y: 48
                Frame { id: lead; text: "└─$ " }
                Item {
                    width: 440
                    height: lead.height
                    TextInput {
                        id: password
                        anchors.fill: parent
                        clip: true
                        color: root.look.ink
                        font: lead.font
                        echoMode: show.on ? TextInput.Normal : TextInput.Password
                        passwordCharacter: "•"
                        passwordMaskDelay: 0
                        readOnly: root.busy
                        selectionColor: root.look.accent; selectedTextColor: root.look.onAccent
                        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
                        activeFocusOnTab: true
                        Accessible.name: "Password for " + root.user
                        onAccepted: root.signIn()
                        // Shift+Tab reaches the name; Up opens the list of people straight away
                        KeyNavigation.backtab: root.typedUser ? nameField : who
                        Keys.onUpPressed: userPick.open(password)
                        onTextEdited: { root.bad = false; root.note = ""; }
                        cursorDelegate: Rectangle {
                            width: 17
                            color: root.look.accent
                            visible: password.activeFocus && !root.busy
                            opacity: blink.running && !blink.on ? 0 : 1
                            Timer { id: blink; property bool on: true; interval: 530; repeat: true; running: password.activeFocus; onTriggered: on = !on }
                        }
                    }
                    Text {
                        visible: password.length === 0 && root.note === ""
                        x: 30
                        text: "password"
                        color: root.look.quiet
                        font: lead.font
                        opacity: root.mode === "white" ? 1 : 0.75
                    }
                }
                Word {
                    id: show
                    property bool on: false
                    look: root.look
                    visible: password.length > 0
                    anchors.verticalCenter: lead.verticalCenter
                    text: on ? "hide" : "show"
                    onPressed: { on = !on; password.forceActiveFocus(); }
                }
                Item { width: 20; height: 1; visible: show.visible }
                Word {
                    look: root.look
                    visible: password.length > 0
                    anchors.verticalCenter: lead.verticalCenter
                    text: "enter"
                    color: root.look.accent
                    Accessible.name: "Sign in"
                    onPressed: root.signIn()
                }
            }
            Text {   // what went wrong, or what is going on
                y: 108
                x: lead.width
                text: root.note !== "" ? root.note : keyboard.capsLock ? "Caps Lock is on" : ""
                textFormat: Text.PlainText
                color: root.bad ? root.look.bad : root.look.quiet
                font.family: "Null Mono"; font.pixelSize: 24
                Accessible.role: Accessible.AlertMessage
                Accessible.name: text
            }
            Pick {
                id: userPick
                look: root.look
                x: 60
                y: -height - 8
                entries: root.people.concat([{ text: "someone else", value: "" }])
                onChosen: value => {
                    root.typedUser = value === "";
                    root.note = ""; root.bad = false; password.clear();
                    if (root.typedUser) { nameField.clear(); nameField.forceActiveFocus(); }
                    else { root.user = value; password.forceActiveFocus(); }
                }
            }
        }
    }

    component Frame: Text {   // the prompt's line drawing
        color: root.look.frame
        font.family: "Null Mono"
        font.pixelSize: 32
        textFormat: Text.PlainText
    }

    // Clock and corners keep to the screen's edges, whatever its shape
    Item {
        id: edges
        readonly property real u: Math.max(0.68, Math.min(root.width / 1920, root.height / 1080))
        width: root.width / u
        height: root.height / u
        scale: u
        transformOrigin: Item.TopLeft
        opacity: root.leaving ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 260 } }

        Column {
            x: 48; y: 36
            Text {
                id: clock
                property var now: new Date()
                Timer { interval: 1000; running: true; repeat: true; onTriggered: clock.now = new Date() }
                text: Qt.formatTime(now, "HH:mm")
                color: root.look.ink
                font.family: "Null Mono"; font.pixelSize: 72
            }
            Text {
                text: Qt.formatDate(clock.now, "dddd, d MMMM")
                color: root.look.quiet
                font.family: "Null Mono"; font.pixelSize: 24
            }
        }
        Row {
            anchors { left: parent.left; bottom: parent.bottom; margins: 48 }
            spacing: 40
            Word {
                id: sessionWord
                look: root.look
                visible: root.sessions.length > 1
                text: visible && root.sessions[root.session] ? root.sessions[root.session].text : ""
                Accessible.name: "Session: " + text + ". Change"
                onPressed: sessionPick.open(password)
            }
            Word {
                look: root.look
                visible: !!keyboard.layouts && keyboard.layouts.length > 1
                text: visible ? keyboard.layouts[keyboard.currentLayout].longName : ""
                Accessible.name: "Keyboard: " + text + ". Next layout"
                onPressed: { keyboard.currentLayout = (keyboard.currentLayout + 1) % keyboard.layouts.length; password.forceActiveFocus(); }
            }
        }
        Pick {
            id: sessionPick
            look: root.look
            x: 48
            y: edges.height - 96 - height
            entries: root.sessions
            onChosen: value => root.session = value
        }
        Row {
            anchors { right: parent.right; bottom: parent.bottom; margins: 48 }
            spacing: 40
            Word { look: root.look; text: "sleep"; visible: sddm.canSuspend; onPressed: sddm.suspend() }
            Word { look: root.look; text: "restart"; visible: sddm.canReboot; onPressed: sddm.reboot() }
            Word { look: root.look; text: "shut down"; visible: sddm.canPowerOff; onPressed: sddm.powerOff() }
        }
    }
}
