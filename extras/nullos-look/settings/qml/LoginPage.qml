// Login & Loading: the login screen (SDDM, one for the whole computer) and the loading
// screen after you sign in (KSplash, yours). Each has its own set of nullos styles and follows the nullos mode or stays in one. The page only runs null-login, which
// keeps the choices, so the command and the page always agree.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

SettingsPage {
    id: pg
    title: "Login & Loading"
    note: "The screen where you sign in, and the one that shows while the desktop starts. Pick any two; they don't have to match."

    readonly property string lnf: "/usr/share/plasma/look-and-feel/"
    readonly property var styles: [
        { id: "horizon", name: "Horizon", login: "Your prompt on the horizon",      loading: "The horizon is the loading bar" },
        { id: "arcade",  name: "Arcade",  login: "Insert password, press enter",    loading: "Blocks fill up, stage by stage" },
        { id: "city",    name: "City",    login: "A rooftop sign in a dark city",   loading: "The lights come on floor by floor" },
        { id: "holo",    name: "Holo",    login: "A display that turns as you type", loading: "The rings lock and count up" },
        { id: "plain",   name: "Plain",   login: "Picture, name, password",         loading: "A name and a progress bar" },
        { id: "card",    name: "Card",    login: "A box in the middle",             loading: "The same box, with a bar" },
        { id: "side",    name: "Side",    login: "A panel beside your wallpaper",   loading: "The same panel, with a bar" } ]
    // loading screens without a login screen of their own: animations inside the Horizon splash
    readonly property var extras: [
        { id: "terminal", name: "Terminal", loading: "The boot log types itself",       file: "Terminal.qml" },
        { id: "pulse",    name: "Pulse",    loading: "The mark breathes in a ring",     file: "Pulse.qml" },
        { id: "scan",     name: "Scan",     loading: "A scanline draws the mark",       file: "Scan.qml" },
        { id: "minimal",  name: "Minimal",  loading: "The mark and a thin bar",         file: "Minimal.qml" } ]
    readonly property var loaders: styles.concat(extras)
    readonly property var looks: [ { id: "follow", name: "Follow the mode" }, { id: "dark", name: "Always Dark" }, { id: "color", name: "Always Color" }, { id: "white", name: "Always White" } ]
    property var now: ({ mode: "dark", login: "horizon", login_look: "follow", loading: "horizon", loading_look: "follow" })
    property var themes: []                // other SDDM themes: {id, name}
    property var splashes: []              // other splashes: {id, name}
    property string sddmTheme: "nullos"
    property bool working: false
    readonly property bool ours: sddmTheme === "nullos"
    readonly property bool oursLoading: loaders.some(function (s) { return s.id === now.loading })
    readonly property string loginLook: now.login_look === "follow" ? now.mode : now.login_look
    readonly property string loadingLook: now.loading_look === "follow" ? now.mode : now.loading_look

    function metaValue(text, key) { var m = text.match(new RegExp("^" + key + "=(.*)$", "m")); return m ? m[1].trim() : "" }
    function splashId(style, look) { return "org.nullos." + (style === "horizon" || extras.some(function (e) { return e.id === style }) ? "" : "splash." + style + ".") + look + ".desktop" }
    function refresh() {
        var got = {}
        nullos.read("null-login", ["get"]).split("\n").forEach(function (l) { var i = l.indexOf("="); if (i > 0) got[l.slice(0, i)] = l.slice(i + 1).trim() })
        if (got.login) now = got
        var conf = nullos.read("sh", ["-c", "cat /etc/sddm.conf /etc/sddm.conf.d/*.conf 2>/dev/null"]), cur = ""
        conf.split("\n").forEach(function (l) { var m = l.match(/^Current=(.*)$/); if (m) cur = m[1].trim() })
        sddmTheme = cur || "breeze"
        var list = []
        nullos.read("ls", ["/usr/share/sddm/themes"]).split("\n").forEach(function (d) {
            if (!d || d === "nullos") return
            var meta = nullos.readFile("/usr/share/sddm/themes/" + d + "/metadata.desktop")
            if (meta) list.push({ id: d, name: metaValue(meta, "Name") || d })
        })
        themes = list
        var sp = []
        nullos.read("ls", [lnf]).split("\n").forEach(function (d) {
            if (!d || d.indexOf("org.nullos.") === 0 || !nullos.exists(lnf + d + "/contents/splash")) return
            sp.push({ id: d, name: (nullos.readFile(lnf + d + "/metadata.json").match(/"Name"\s*:\s*"([^"]+)"/) || [])[1] || d })
        })
        splashes = sp
    }
    function run(args) { message = ""; working = true; nullos.start("null-login", "null-login", args) }
    property string next: ""               // the style to set once SDDM uses our theme again
    function setSddmTheme(id) {
        message = ""; working = true
        nullos.start("sddm", "pkexec", ["/usr/bin/tee", "/etc/sddm.conf.d/20-nullos-theme.conf"], "[Theme]\nCurrent=" + id + "\nCursorTheme=breeze_cursors\n")
    }
    function pickLogin(style) { if (ours) run(["login", style]); else { next = style; setSddmTheme("nullos") } }

    Component.onCompleted: refresh()
    Connections {
        target: nullos
        function onDone(tag, code, out) {
            if (tag !== "sddm" && tag !== "null-login") return
            pg.working = false
            if (code !== 0 && code !== 126) pg.message = out       // 126: the password window was closed
            var style = pg.next; pg.next = ""
            if (tag === "sddm" && code === 0 && style) { pg.sddmTheme = "nullos"; pg.run(["login", style]) }
            else pg.refresh()
        }
    }

    // the pictures, four to a row, in the look you'd get; loading screens play while you hover them
    component Styles: GridLayout {
        id: row
        property string kind
        property string current
        property string look
        signal picked(string style)
        Layout.fillWidth: true
        columns: 4
        uniformCellWidths: true
        columnSpacing: Kirigami.Units.largeSpacing
        rowSpacing: Kirigami.Units.largeSpacing
        Repeater {
            model: row.kind === "login" ? pg.styles : pg.loaders
            delegate: Choice {
                id: tile
                required property var modelData
                Layout.alignment: Qt.AlignTop
                name: modelData.name
                blurb: modelData[row.kind]
                enabled: !pg.working
                current: row.current === modelData.id
                onClicked: if (!current) row.picked(modelData.id)
                Image {
                    anchors.fill: parent
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    source: "file://" + (row.kind === "login" ? "/usr/share/nullos/login-previews/" + modelData.id + "-" + row.look + ".png"
                                                              : modelData.file ? "/usr/share/nullos/loading-previews/" + modelData.id + "-" + row.look + ".png"
                                                              : pg.lnf + pg.splashId(modelData.id, row.look) + "/contents/previews/splash.png")
                }
                property int step: 0
                Timer {
                    interval: 650; repeat: true; running: live.active
                    onTriggered: tile.step = tile.step >= 5 ? 5 : tile.step + 1
                    onRunningChanged: tile.step = 1
                }
                Item {   // drawn at a screen's size and scaled down, so it looks like the real one
                    width: 1280; height: 800
                    transformOrigin: Item.TopLeft
                    scale: parent ? Math.max(parent.width / width, parent.height / height) : 1
                    Loader {
                        id: live
                        anchors.fill: parent
                        active: row.kind === "loading" && tile.hovered && tile.visible
                        asynchronous: true
                        source: "file://" + pg.lnf + pg.splashId(tile.modelData.id, row.look) + "/contents/splash/" + (tile.modelData.file ? "animations/" + tile.modelData.file
                                                                                                          : tile.modelData.id === "horizon" ? "animations/Horizon.qml" : "Splash.qml")
                    }
                    Binding { target: live.item; property: "stage"; value: tile.step; when: live.status === Loader.Ready }
                }
            }
        }
    }
    // a drop-down that goes back to what is really set when a change is refused
    component Drop: QQC2.ComboBox {
        id: drop
        property int want
        enabled: !pg.working
        Layout.preferredWidth: Kirigami.Units.gridUnit * 12
        currentIndex: want
        onWantChanged: currentIndex = want
        onCountChanged: currentIndex = want
        Connections { target: pg; function onWorkingChanged() { if (!pg.working) drop.currentIndex = drop.want } }
    }
    component Look: Drop {
        property string value
        signal picked(string look)
        model: pg.looks.map(function (l) { return l.name })
        want: Math.max(0, pg.looks.findIndex(function (l) { return l.id === value }))
        onActivated: function (i) { picked(pg.looks[i].id) }
    }

    Section {
        title: "Login screen"
        Styles { kind: "login"; current: pg.ours ? pg.now.login : ""; look: pg.loginLook; onPicked: function (s) { pg.pickLogin(s) } }
        Row2 {
            visible: pg.ours
            label: "Colors"
            sub: pg.now.login_look === "follow" ? "Changes with your mode" : "Stays the same whatever the mode"
            Look { value: pg.now.login_look; onPicked: function (l) { pg.run(["look", "login", l]) } }
        }
        Row2 {
            label: "Try it"
            sub: "Opens the login screen in a window; nothing signs in"
            QQC2.Button {
                text: "Test"; icon.name: "media-playback-start"
                onClicked: nullos.start("test", "sddm-greeter-qt6", ["--test-mode", "--theme", "/usr/share/sddm/themes/" + pg.sddmTheme])
            }
        }
        Row2 {
            visible: pg.themes.length > 0
            label: "Another login screen"
            sub: "KDE's own, or any other installed; asks for your password"
            Drop {
                model: ["Use a nullos one"].concat(pg.themes.map(function (t) { return t.name }))
                want: 1 + pg.themes.findIndex(function (t) { return t.id === pg.sddmTheme })
                onActivated: function (i) { pg.setSddmTheme(i === 0 ? "nullos" : pg.themes[i - 1].id) }
            }
        }
        QQC2.Label {
            Layout.fillWidth: true; wrapMode: Text.WordWrap; opacity: 0.6
            text: "The login screen is shared by everyone on this computer."
        }
    }

    Section {
        title: "Loading screen"
        Styles { kind: "loading"; current: pg.now.loading; look: pg.loadingLook; onPicked: function (s) { pg.run(["loading", s]) } }
        Row2 {
            visible: pg.oursLoading
            label: "Colors"
            sub: pg.now.loading_look === "follow" ? "Changes with your mode" : "Stays the same whatever the mode"
            Look { value: pg.now.loading_look; onPicked: function (l) { pg.run(["look", "loading", l]) } }
        }
        Row2 {
            visible: pg.now.loading !== "none"
            label: "Try it"
            sub: "Plays the loading screen in a window, about 8 seconds"
            QQC2.Button {
                text: "Preview"; icon.name: "media-playback-start"
                onClicked: nullos.start("test", "ksplashqml", ["--test", "--window", pg.oursLoading ? pg.splashId(pg.now.loading, pg.loadingLook) : pg.now.loading])
            }
        }
        Row2 {
            label: "Something else"
            sub: pg.now.loading === "none" ? "Nothing shows; the desktop appears when it's ready" : "No loading screen, or another theme's"
            Drop {
                id: other
                readonly property var ids: [pg.now.loading_style || "horizon", "none"].concat(pg.splashes.map(function (s) { return s.id }))
                model: ["Use a nullos one", "None"].concat(pg.splashes.map(function (s) { return s.name }))
                want: pg.oursLoading ? 0 : Math.max(0, ids.indexOf(pg.now.loading))
                onActivated: function (i) { if (i > 0 || !pg.oursLoading) pg.run(["loading", ids[i]]) }
            }
        }
    }
}
