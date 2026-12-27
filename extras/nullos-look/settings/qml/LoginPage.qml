// Login & Loading: the login screen (SDDM, one for the whole computer) and the loading
// screen after you sign in (KSplash, yours). Each can follow the nullos mode, which is
// how null-mode sets them, or stay fixed: ~/.config/nullos-login tells null-mode which.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "Kcfg.js" as Kcfg

SettingsPage {
    id: pg
    title: "Login & Loading"
    note: "The screen where you sign in, and the one that shows while the desktop starts."

    readonly property string prefsFile: nullos.home + "/.config/nullos-login"
    readonly property var looks: [ { id: "dark", name: "Dark" }, { id: "color", name: "Color" }, { id: "white", name: "White" } ]
    property var themes: []                // SDDM themes: {id, name, dir, shot}
    property string sddmTheme: ""
    property string nullLook: "dark"       // the nullos login theme's look now
    property string loginPref: "follow"
    property string splashPref: "follow"
    property string splashTheme: ""
    property string splashEngine: ""
    property var splashes: []              // Global Themes that have a splash: {id, name}
    property string animation: "horizon"   // which nullos loading animation (~/.config/nullos-splash.conf)
    readonly property var animations: [
        { id: "horizon",  file: "Horizon.qml",  name: "Horizon",  blurb: "The horizon line draws outwards while the mark glitches in" },
        { id: "terminal", file: "Terminal.qml", name: "Terminal", blurb: "The boot log types itself under your prompt" },
        { id: "pulse",    file: "Pulse.qml",    name: "Pulse",    blurb: "The mark breathes inside a ring that fills" },
        { id: "scan",     file: "Scan.qml",     name: "Scan",     blurb: "A scanline sweeps down and draws the mark" },
        { id: "minimal",  file: "Minimal.qml",  name: "Minimal",  blurb: "The mark and a thin bar; no effects" }
    ]
    // the animations live in the Horizon style's loading screen; the other styles bring their own
    readonly property bool nullSplash: splashEngine !== "none" && /^org\.nullos\.(dark|color|white)\.desktop$/.test(splashTheme)
    property string style: "horizon"       // the sign-in style (null-login): login screen and loading screen together
    readonly property var styles: [
        { id: "horizon", name: "Horizon", blurb: "Your prompt on the horizon" },
        { id: "arcade",  name: "Arcade",  blurb: "An arcade cabinet" },
        { id: "city",    name: "City",    blurb: "The city lights up as it loads" },
        { id: "holo",    name: "Holo",    blurb: "Holographic rings around the mark" }
    ]
    function stylePreview(st) {
        var m = nullos.mode || "dark"
        return "file:///usr/share/plasma/look-and-feel/" + (st === "horizon" ? "org.nullos." + m : "org.nullos.splash." + st + "." + m) + ".desktop/contents/previews/splash.png"
    }

    function pref(key) {
        var m = nullos.readFile(prefsFile).match(new RegExp("^" + key + "=(.*)$", "m"))
        return m ? m[1].trim() : "follow"
    }
    function savePrefs(login, splash) {
        nullos.start("prefs", "sh", ["-c", "mkdir -p \"$(dirname \"$1\")\" && printf 'login=%s\\nsplash=%s\\n' \"$2\" \"$3\" > \"$1\"", "sh", prefsFile, login, splash])
    }
    function metaValue(text, key) { var m = text.match(new RegExp("^" + key + "=(.*)$", "m")); return m ? m[1].trim() : "" }
    function refresh() {
        var list = []
        nullos.read("ls", ["/usr/share/sddm/themes"]).split("\n").forEach(function (d) {
            if (!d) return
            var dir = "/usr/share/sddm/themes/" + d, meta = nullos.readFile(dir + "/metadata.desktop")
            if (!meta) return
            var shot = metaValue(meta, "Screenshot")
            list.push({ id: d, name: metaValue(meta, "Name") || d, dir: dir, shot: shot ? dir + "/" + shot : "" })
        })
        themes = list.sort(function (a, b) { return (b.id === "nullos") - (a.id === "nullos") || a.name.localeCompare(b.name) })
        var conf = nullos.read("sh", ["-c", "cat /etc/sddm.conf /etc/sddm.conf.d/*.conf 2>/dev/null"])
        var cur = ""; conf.split("\n").forEach(function (l) { var m = l.match(/^Current=(.*)$/); if (m) cur = m[1].trim() })
        sddmTheme = cur || "breeze"
        nullLook = metaValue(nullos.readFile("/usr/share/sddm/themes/nullos/theme.conf.user"), "look") || "dark"
        loginPref = pref("login"); splashPref = pref("splash")
        splashTheme = Kcfg.get(nullos, "ksplashrc", ["KSplash"], "Theme", "org.nullos.dark.desktop")
        splashEngine = Kcfg.get(nullos, "ksplashrc", ["KSplash"], "Engine", "KSplashQML")
        animation = Kcfg.get(nullos, "nullos-splash.conf", ["Splash"], "animation", "horizon")
        var st = nullos.readFile(nullos.home + "/.config/nullos-login-style").trim()
        style = ["horizon", "arcade", "city", "holo"].indexOf(st) >= 0 ? st : "horizon"
        var sp = []
        nullos.read("ls", ["/usr/share/plasma/look-and-feel"]).split("\n").forEach(function (d) {
            if (!d || !nullos.exists("/usr/share/plasma/look-and-feel/" + d + "/contents/splash")) return
            var meta = nullos.readFile("/usr/share/plasma/look-and-feel/" + d + "/metadata.json")
            var n = (meta.match(/"Name"\s*:\s*"([^"]+)"/) || [])[1] || d
            sp.push({ id: d, name: n })
        })
        splashes = sp
    }
    // the splash choices: follow, each nullos look, other themes' splashes, none
    readonly property var splashChoices: {
        var c = [ { v: "follow", name: "Follow the mode" } ]
        looks.forEach(function (l) { c.push({ v: "org.nullos." + l.id + ".desktop", name: "nullos " + l.name }) })
        splashes.forEach(function (s) { if (s.id.indexOf("org.nullos.") !== 0) c.push({ v: s.id, name: s.name }) })
        c.push({ v: "none", name: "None (straight to the desktop)" })
        return c
    }
    function setSplash(v) {
        savePrefs(loginPref, v)
        // a nullos splash comes in the sign-in style picked with null-login
        var m = v === "follow" ? [v, nullos.mode || "dark"] : v.match(/^org\.nullos\.(dark|color|white)\.desktop$/)
        var style = nullos.readFile(nullos.home + "/.config/nullos-login-style").trim()
        var theme = !m ? v : "org.nullos." + (["arcade", "city", "holo"].indexOf(style) >= 0 ? "splash." + style + "." : "") + m[1] + ".desktop"
        if (v === "none") {
            nullos.start("splash", "sh", ["-c", "kwriteconfig6 --file ksplashrc --group KSplash --key Engine none && kwriteconfig6 --file ksplashrc --group KSplash --key Theme None"])
        } else {
            nullos.start("splash", "sh", ["-c", "kwriteconfig6 --file ksplashrc --group KSplash --key Engine KSplashQML && kwriteconfig6 --file ksplashrc --group KSplash --key Theme \"$1\"", "sh", theme])
        }
    }
    function setLoginLook(v) {
        savePrefs(v, splashPref)
        nullos.start("login", "pkexec", ["/usr/libexec/nullos-login-look", v === "follow" ? (nullos.mode || "dark") : v])
    }
    function setSddmTheme(id) {
        nullos.start("login", "pkexec", ["/usr/bin/tee", "/etc/sddm.conf.d/20-nullos-theme.conf"],
                     "[Theme]\nCurrent=" + id + "\nCursorTheme=breeze_cursors\n")
    }

    Component.onCompleted: refresh()
    Connections {
        target: nullos
        function onDone(tag, code, out) {
            if (tag !== "login" && tag !== "splash" && tag !== "prefs" && tag !== "anim" && tag !== "style") return
            if (code !== 0 && code !== 126) pg.message = out
            pg.refresh()
        }
    }

    // ================= sign-in style (both screens together)
    Section {
        title: "Sign-in style"
        QQC2.Label {
            Layout.fillWidth: true; wrapMode: Text.WordWrap; opacity: 0.7
            text: "A matching login screen and loading screen, in your mode's colours."
        }
        GridLayout {
            Layout.fillWidth: true
            columns: 4
            columnSpacing: Kirigami.Units.largeSpacing
            Repeater {
                model: pg.styles
                delegate: Choice {
                    required property var modelData
                    name: modelData.name
                    blurb: modelData.blurb
                    current: pg.style === modelData.id
                    onClicked: nullos.start("style", "null-login", [modelData.id])
                    Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; source: pg.stylePreview(modelData.id) }
                }
            }
        }
    }

    // ================= login screen
    Section {
        title: "Login screen"
        RowLayout {
            spacing: Kirigami.Units.largeSpacing
            Repeater {
                model: pg.themes
                delegate: Choice {
                    required property var modelData
                    name: modelData.name
                    blurb: modelData.id === "nullos" ? "Your prompt on the horizon" : ""
                    current: pg.sddmTheme === modelData.id
                    onClicked: pg.setSddmTheme(modelData.id)
                    Image {
                        anchors.fill: parent
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        source: modelData.id === "nullos"
                                ? "file:///usr/share/plasma/look-and-feel/org.nullos." + pg.nullLook + ".desktop/contents/previews/splash.png"
                                : (modelData.shot ? "file://" + modelData.shot : "")
                    }
                }
            }
            Item { Layout.fillWidth: true; Layout.preferredWidth: 1; visible: pg.themes.length < 3 }
            Item { Layout.fillWidth: true; Layout.preferredWidth: 1; visible: pg.themes.length < 2 }
        }
        Row2 {
            visible: pg.sddmTheme === "nullos"
            label: "nullos look"
            sub: pg.loginPref === "follow" ? "Changes with your mode (now " + pg.nullLook + ")" : "Stays the same whatever the mode"
            QQC2.ComboBox {
                Layout.preferredWidth: Kirigami.Units.gridUnit * 11
                model: ["Follow the mode"].concat(pg.looks.map(function (l) { return "Always " + l.name }))
                currentIndex: pg.loginPref === "follow" ? 0 : 1 + pg.looks.findIndex(function (l) { return l.id === pg.loginPref })
                onActivated: function (i) { pg.setLoginLook(i === 0 ? "follow" : pg.looks[i - 1].id) }
            }
        }
        Row2 {
            label: "Try it"
            sub: "Opens the login screen in a window; nothing signs in"
            QQC2.Button {
                text: "Test"; icon.name: "media-playback-start"
                onClicked: nullos.start("test", "sddm-greeter-qt6", ["--test-mode", "--theme", "/usr/share/sddm/themes/" + pg.sddmTheme])
            }
        }
        QQC2.Label {
            Layout.fillWidth: true; wrapMode: Text.WordWrap; opacity: 0.6
            text: "The login screen is shared by everyone on this computer."
        }
    }

    // ================= loading screen
    Section {
        title: "Loading screen"
        Row2 {
            label: "After you sign in"
            sub: pg.splashEngine === "none" ? "Nothing: the desktop appears when it's ready" : "Now: " + pg.splashTheme
            QQC2.ComboBox {
                Layout.preferredWidth: Kirigami.Units.gridUnit * 14
                model: pg.splashChoices.map(function (c) { return c.name })
                currentIndex: Math.max(0, pg.splashChoices.findIndex(function (c) { return c.v === pg.splashPref }))
                onActivated: function (i) { pg.setSplash(pg.splashChoices[i].v) }
            }
        }
        // ---- the animation, for the Horizon style's loading screen: live tiles, hover one to play it
        QQC2.Label { visible: pg.nullSplash; text: "Animation"; font.bold: true; Layout.topMargin: Kirigami.Units.smallSpacing }
        QQC2.Label {
            visible: pg.splashEngine !== "none" && pg.style !== "horizon" && pg.splashTheme.indexOf("org.nullos.splash.") === 0
            Layout.fillWidth: true; wrapMode: Text.WordWrap; opacity: 0.7
            text: "The " + pg.style.charAt(0).toUpperCase() + pg.style.slice(1) + " style has its own animation. Pick Horizon above to choose from more."
        }
        GridLayout {
            visible: pg.nullSplash
            Layout.fillWidth: true
            columns: 3
            columnSpacing: Kirigami.Units.largeSpacing
            rowSpacing: Kirigami.Units.largeSpacing
            Repeater {
                model: pg.nullSplash ? pg.animations : []
                delegate: Choice {
                    id: tile
                    required property var modelData
                    name: modelData.name
                    blurb: modelData.blurb
                    current: pg.animation === modelData.id
                    onClicked: nullos.start("anim", "kwriteconfig6", Kcfg.set("nullos-splash.conf", ["Splash"], "animation", modelData.id))
                    // plays while you hover it (and the chosen one), from the start each time
                    readonly property bool playing: hovered || current
                    property int step: 3
                    Timer {
                        interval: 650; repeat: true; running: tile.playing
                        onTriggered: {
                            if (tile.step >= 6) { live.active = false; tile.step = 0; live.active = true }
                            else tile.step++
                        }
                        onRunningChanged: if (running) { live.active = false; tile.step = 0; live.active = true } else tile.step = 3
                    }
                    Loader {
                        id: live
                        anchors.fill: parent
                        asynchronous: true
                        source: "file:///usr/share/plasma/look-and-feel/" + pg.splashTheme + "/contents/splash/animations/" + tile.modelData.file
                    }
                    Binding { target: live.item; property: "stage"; value: Math.min(tile.step, 5); when: live.status === Loader.Ready }
                }
            }
        }
        RowLayout {
            visible: pg.splashEngine !== "none"
            spacing: Kirigami.Units.largeSpacing
            Image {
                visible: !pg.nullSplash
                Layout.preferredWidth: Kirigami.Units.gridUnit * 16
                Layout.preferredHeight: width * 9 / 16
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                source: "file:///usr/share/plasma/look-and-feel/" + pg.splashTheme + "/contents/previews/splash.png"
            }
            QQC2.Button {
                text: "Preview full screen"; icon.name: "media-playback-start"
                onClicked: nullos.start("test", "ksplashqml", ["--test", "--window", pg.splashTheme])
            }

        }
    }
}
