// Keyboard: layouts and extra keys (~/.config/kxkbrc, then KWin is told to reload), key repeat
// and Num Lock (~/.config/kcminputrc, which KWin watches). Shortcuts open KDE's own editor.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "Kcfg.js" as Kcfg

SettingsPage {
    id: pg
    title: "Keyboard"
    property var all: []          // [{code, name}] every layout xkb knows
    property var layouts: []      // codes in use, the first is the main one
    property var variants: []
    property var options: []      // xkb options, e.g. "caps:escape"
    property string repeat: "repeat"
    property int delay: 600
    property real rate: 25
    property int numlock: 2
    readonly property var capsOpts: [["", "Caps Lock"], ["caps:escape", "Escape"], ["caps:ctrl_modifier", "Ctrl"], ["caps:backspace", "Backspace"], ["caps:none", "Nothing"]]
    readonly property var composeOpts: [["", "None"], ["compose:ralt", "Right Alt"], ["compose:menu", "Menu key"], ["compose:rctrl", "Right Ctrl"]]
    readonly property var delays: [250, 400, 600, 800, 1000]
    readonly property var rates: [10, 15, 25, 35, 50]

    function loadAll() {
        var txt = nullos.readFile("/usr/share/X11/xkb/rules/evdev.lst") || nullos.readFile("/usr/share/X11/xkb/rules/base.lst")
        var out = [], part = ""
        txt.split("\n").forEach(function (l) {
            if (l.indexOf("!") === 0) { part = l.trim(); return }
            var m
            if (part === "! layout" && (m = l.match(/^\s+(\S+)\s+(.+)$/)) && m[1] !== "custom") out.push({ code: m[1], name: m[2].trim() })
            else if (part === "! variant" && (m = l.match(/^\s+(\S+)\s+(\S+):\s+(.+)$/))) out.push({ code: m[2] + "(" + m[1] + ")", name: m[3].trim() })
        })
        all = out.sort(function (a, b) { return a.name.localeCompare(b.name) })
    }
    function nameOf(code) { for (var i = 0; i < all.length; i++) if (all[i].code === code) return all[i].name; return code }
    function list(v) { return v.trim() === "" ? [] : v.split(",").map(function (x) { return x.trim() }) }
    function refresh() {
        layouts = list(Kcfg.get(nullos, "kxkbrc", ["Layout"], "LayoutList", ""))
        if (!layouts.length) layouts = ["us"]
        variants = Kcfg.get(nullos, "kxkbrc", ["Layout"], "VariantList", "").split(",")
        options = list(Kcfg.get(nullos, "kxkbrc", ["Layout"], "Options", ""))
        repeat = Kcfg.get(nullos, "kcminputrc", ["Keyboard"], "KeyRepeat", "repeat")
        delay = parseInt(Kcfg.get(nullos, "kcminputrc", ["Keyboard"], "RepeatDelay", 600)) || 600
        rate = parseFloat(Kcfg.get(nullos, "kcminputrc", ["Keyboard"], "RepeatRate", 25)) || 25
        numlock = parseInt(Kcfg.get(nullos, "kcminputrc", ["Keyboard"], "NumLock", 2))
    }
    // write the layout group and tell KWin to load it
    function saveLayout(codes, vars, opts) {
        var w = "kwriteconfig6 --file kxkbrc --group Layout --key "
        nullos.start("kbd", "sh", ["-c", w + "Use --type bool true && " + w + "LayoutList \"$1\" && " + w + "VariantList \"$2\" && "
            + w + "Options \"$3\" && " + w + "ResetOldOptions --type bool true && "
            + "dbus-send --session --type=signal /Layouts org.kde.keyboard.reloadConfig",
            "sh", codes.join(","), vars.join(","), opts.join(",")])
    }
    // the layout list Plasma switches between: the main keyboard's first, then the others'
    function base(code) { return code.replace(/\(.*\)$/, "") }
    function variant(code) { var m = code.match(/\((.*)\)$/); return m ? m[1] : "" }
    function current() { return layouts.map(function (l, i) { return l + (variants[i] ? "(" + variants[i] + ")" : "") }) }
    function layoutOf(id) { return kb.prefs.layouts[id] || kb.prefs.layouts[kb.mainId] || current()[0] || "us" }
    function setKeyboardLayout(id, code) {
        kb.mine(["layout", id, code])
        var want = []
        ;[kb.mainId].concat(kb.added.map(function (d) { return d.id })).forEach(function (k) {
            var c = kb.prefs.layouts[k]
            if (c && want.indexOf(c) < 0) want.push(c)
        })
        if (!want.length) want = [code]
        saveLayout(want.map(base), want.map(variant), options)
    }
    function variantsFor(n) { var v = []; for (var i = 0; i < n; i++) v.push(variants[i] || ""); return v }
    // the option of one kind in use (caps:, compose:) and swapping it for another
    function optOf(prefix) { for (var i = 0; i < options.length; i++) if (options[i].indexOf(prefix) === 0) return options[i]; return "" }
    function setOpt(prefix, value) {
        var o = options.filter(function (x) { return x.indexOf(prefix) !== 0 })
        if (value) o.push(value)
        saveLayout(layouts, variantsFor(layouts.length), o)
    }
    function setInput(key, value) { nullos.start("kbd", "kwriteconfig6", Kcfg.set("kcminputrc", ["Keyboard"], key, value, true)) }
    function indexIn(pairs, v) { for (var i = 0; i < pairs.length; i++) if (pairs[i][0] === v) return i; return 0 }

    Component.onCompleted: { loadAll(); refresh() }
    Connections {
        target: nullos
        function onDone(tag, code, out) {
            if (tag === "kbd") { if (code !== 0) pg.message = out; pg.refresh(); kb.refresh() }
            else if (tag === "shortcuts" && code !== 0) pg.message = "KDE's shortcut editor isn't installed"
        }
    }

    DevicePicker {
        id: kb
        kind: "keyboard"
        page: pg
        Row2 {
            label: "Layout"
            sub: kb.selected ? "Used when you type on this keyboard" : ""
            QQC2.Button { text: "Detect"; icon.name: "tools-wizard"; enabled: !!kb.selected; onClicked: detect.start() }
            QQC2.ComboBox {
                id: layoutBox
                Layout.preferredWidth: Kirigami.Units.gridUnit * 16
                editable: true                 // type to find one: "Lith" -> Lithuanian
                textRole: "name"
                model: pg.all
                currentIndex: kb.selected ? pg.all.findIndex(function (l) { return l.code === pg.layoutOf(kb.selected.id) }) : -1
                onActivated: function (i) { pg.setKeyboardLayout(kb.selected.id, pg.all[i].code) }
                onAccepted: { var i = find(editText); if (i >= 0) { currentIndex = i; pg.setKeyboardLayout(kb.selected.id, pg.all[i].code) } }
            }
        }
    }

    Section {
        title: "Typing (every keyboard)"
        Row2 {
            label: "When you hold a key"
            QQC2.ComboBox {
                Layout.preferredWidth: Kirigami.Units.gridUnit * 10
                model: ["Repeat it", "Show accents", "Do nothing"]
                currentIndex: ["repeat", "accent", "nothing"].indexOf(pg.repeat) < 0 ? 0 : ["repeat", "accent", "nothing"].indexOf(pg.repeat)
                onActivated: function (i) { pg.setInput("KeyRepeat", ["repeat", "accent", "nothing"][i]) }
            }
        }
        Row2 {
            label: "Repeat starts after"
            enabled: pg.repeat === "repeat"
            QQC2.ComboBox {
                Layout.preferredWidth: Kirigami.Units.gridUnit * 10
                model: pg.delays.map(function (d) { return d + " ms" })
                currentIndex: Math.max(0, pg.delays.indexOf(pg.delay))
                onActivated: function (i) { pg.setInput("RepeatDelay", pg.delays[i]) }
            }
        }
        Row2 {
            label: "Repeat speed"
            enabled: pg.repeat === "repeat"
            QQC2.ComboBox {
                Layout.preferredWidth: Kirigami.Units.gridUnit * 10
                model: pg.rates.map(function (r) { return r + " a second" })
                currentIndex: Math.max(0, pg.rates.indexOf(Math.round(pg.rate)))
                onActivated: function (i) { pg.setInput("RepeatRate", pg.rates[i]) }
            }
        }
        Row2 {
            label: "Num Lock when the computer starts"
            QQC2.ComboBox {
                Layout.preferredWidth: Kirigami.Units.gridUnit * 10
                model: ["On", "Off", "Leave as it was"]
                currentIndex: pg.numlock >= 0 && pg.numlock <= 2 ? pg.numlock : 2
                onActivated: function (i) { pg.setInput("NumLock", i) }
            }
        }
        Row2 {
            label: "Try it"
            QQC2.TextField { placeholderText: "Type here to test"; Layout.preferredWidth: Kirigami.Units.gridUnit * 14 }
        }
    }

    Section {
        title: "Extra keys (every keyboard)"
        Row2 {
            label: "Caps Lock works as"
            QQC2.ComboBox {
                Layout.preferredWidth: Kirigami.Units.gridUnit * 10
                model: pg.capsOpts.map(function (p) { return p[1] })
                currentIndex: pg.indexIn(pg.capsOpts, pg.optOf("caps:"))
                onActivated: function (i) { pg.setOpt("caps:", pg.capsOpts[i][0]) }
            }
        }
        Row2 {
            label: "Compose key"
            sub: "Press it, then two keys, to type letters like é or ñ"
            QQC2.ComboBox {
                Layout.preferredWidth: Kirigami.Units.gridUnit * 10
                model: pg.composeOpts.map(function (p) { return p[1] })
                currentIndex: pg.indexIn(pg.composeOpts, pg.optOf("compose:"))
                onActivated: function (i) { pg.setOpt("compose:", pg.composeOpts[i][0]) }
            }
        }
        Row2 {
            label: "Keyboard shortcuts"
            sub: "Change the keys for the start menu, screenshots, windows and more"
            QQC2.Button { text: "Edit shortcuts"; icon.name: "preferences-desktop-keyboard-shortcut"; onClicked: nullos.start("shortcuts", "kcmshell6", ["kcm_keys"]) }
        }
    }

    // Detect: press the keys printed Q and Z, then the one right of left Shift. Keys report
    // where they sit, not what's printed on them, so this tells the families apart (QWERTY,
    // QWERTZ, AZERTY, Dvorak; US or European shape) and suggests that family's layouts,
    // your region's first. The watcher says which keyboard the keys came from.
    QQC2.Dialog {
        id: detect
        parent: QQC2.Overlay.overlay
        x: parent ? Math.round((parent.width - width) / 2) : 0
        y: parent ? Math.round((parent.height - height) / 3) : 0
        width: Math.min(parent ? parent.width - 40 : 500, Kirigami.Units.gridUnit * 26)
        modal: true
        title: "Detect the layout of " + (kb.selected ? kb.selected.name : "")
        contentHeight: detectCol.implicitHeight   // the window's X cancels
        property int step: 0
        property var codes: []
        property var found: []
        property string family: ""
        property string wrong: ""
        readonly property var asks: ["Press the key with Q printed on it", "Press the key with Z printed on it", "Press the key just right of the left Shift key"]
        function start() { step = 0; codes = []; found = []; family = ""; wrong = ""; open(); catcher.forceActiveFocus() }
        function got(evdev) {
            // the watcher notes the keyboard a moment after the key: check it then
            checkLater.code = evdev
            checkLater.restart()
        }
        function accept(evdev) {
            var typed = nullos.readFile("/run/nullos/active-keyboard").trim()
            if (typed && kb.selected && typed !== kb.selected.id) { wrong = "That key came from another keyboard. Press it on " + kb.selected.name + "."; return }
            wrong = ""
            codes = codes.concat([evdev]); step++
            if (step === 3) finish()
        }
        function finish() {
            var q = codes[0], z = codes[1], iso = codes[2] === 86      // 86 = KEY_102ND, only on European boards
            var fams = {
                qwerty: iso ? ["gb", "ie", "lt", "lv", "ee", "pl", "es", "it", "pt", "se", "no", "dk", "fi", "nl", "gr", "tr", "ru", "ua"] : ["us", "lt", "pl", "ru", "ua", "lv", "ee", "ca"],
                qwertz: ["de", "ch", "at", "cz", "sk", "hu", "si", "hr", "rs"],
                azerty: ["fr", "be"],
                dvorak: ["us(dvorak)", "gb(dvorak)"]
            }
            family = q === 16 && z === 44 ? "qwerty" : q === 16 && z === 21 ? "qwertz" : q === 30 && z === 17 ? "azerty" : q === 45 ? "dvorak" : ""
            var list = family ? fams[family] : []
            var region = (Qt.locale().name.split("_")[1] || "").toLowerCase()
            if (region === "uk") region = "gb"
            list = list.filter(function (c) { return pg.all.some(function (l) { return l.code === c }) })
            if (list.indexOf(region) > 0) { list.splice(list.indexOf(region), 1); list.unshift(region) }
            found = list.map(function (c) { return { code: c, name: pg.nameOf(c) } })
        }
        Timer { id: checkLater; interval: 200; property int code: 0; onTriggered: detect.accept(code) }
        ColumnLayout {
            id: detectCol
            width: detect.availableWidth
            spacing: Kirigami.Units.largeSpacing
            Item {      // takes the keys while the questions show
                id: catcher
                focus: detect.step < 3
                Layout.preferredHeight: 1
                Keys.onPressed: function (e) {
                    e.accepted = true
                    if (detect.step < 3 && e.nativeScanCode > 8 && !e.isAutoRepeat && !checkLater.running) detect.got(e.nativeScanCode - 8)
                }
            }
            QQC2.Label {
                visible: detect.step < 3
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                font.pointSize: Qt.application.font.pointSize * 1.3
                text: detect.asks[Math.min(detect.step, 2)]
            }
            QQC2.Label { visible: detect.step < 3; text: "Step " + (detect.step + 1) + " of 3"; opacity: 0.6 }
            QQC2.Label { visible: detect.wrong !== ""; Layout.fillWidth: true; wrapMode: Text.WordWrap; text: detect.wrong; color: Kirigami.Theme.negativeTextColor }
            QQC2.Label {
                visible: detect.step === 3
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: detect.found.length ? "Looks like a " + detect.family.toUpperCase() + " keyboard" + (detect.family === "qwerty" ? (detect.codes[2] === 86 ? " (European shape)" : " (US shape)") : "") + ". Pick the language printed on it:"
                                          : "Couldn't tell from those keys. Pick the layout from the list instead."
            }
            QQC2.ComboBox {
                id: suggest
                visible: detect.step === 3 && detect.found.length > 0
                Layout.fillWidth: true
                textRole: "name"
                model: detect.found
            }
            RowLayout {
                visible: detect.step === 3
                QQC2.Button { text: "Try again"; onClicked: detect.start() }
                Item { Layout.fillWidth: true }
                QQC2.Button {
                    visible: detect.found.length > 0
                    text: "Use this layout"
                    highlighted: true
                    onClicked: { pg.setKeyboardLayout(kb.selected.id, detect.found[suggest.currentIndex].code); detect.close() }
                }
            }
        }
    }
}
