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
        var out = [], on = false
        txt.split("\n").forEach(function (l) {
            if (l.indexOf("!") === 0) { on = l.trim() === "! layout"; return }
            var m = on && l.match(/^\s+(\S+)\s+(.+)$/)
            if (m && m[1] !== "custom") out.push({ code: m[1], name: m[2].trim() })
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
    function variantsFor(n) { var v = []; for (var i = 0; i < n; i++) v.push(variants[i] || ""); return v }
    function addLayout(code) {
        if (layouts.indexOf(code) >= 0) return
        saveLayout(layouts.concat([code]), variantsFor(layouts.length).concat([""]), options)
    }
    function removeLayout(i) {
        var c = layouts.slice(), v = variantsFor(layouts.length)
        c.splice(i, 1); v.splice(i, 1)
        saveLayout(c, v, options)
    }
    function makeMain(i) {
        var c = layouts.slice(), v = variantsFor(layouts.length)
        c.unshift(c.splice(i, 1)[0]); v.unshift(v.splice(i, 1)[0])
        saveLayout(c, v, options)
    }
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
            if (tag === "kbd") { if (code !== 0) pg.message = out; pg.refresh() }
            else if (tag === "shortcuts" && code !== 0) pg.message = "KDE's shortcut editor isn't installed"
        }
    }

    DeviceGuard { kind: "keyboard"; page: pg }

    Section {
        title: "Layouts"
        Repeater {
            model: pg.layouts
            delegate: Row2 {
                required property var modelData
                required property int index
                label: pg.nameOf(modelData)
                sub: index === 0 ? "Main layout" : ""
                QQC2.Button { visible: index > 0; text: "Make main"; onClicked: pg.makeMain(index) }
                QQC2.Button {
                    icon.name: "list-remove"
                    enabled: pg.layouts.length > 1
                    QQC2.ToolTip.text: "Remove"; QQC2.ToolTip.visible: hovered
                    onClicked: pg.removeLayout(index)
                }
            }
        }
        Row2 {
            label: "Add a layout"
            sub: pg.layouts.length > 1 ? "Switch layouts with Meta+Alt+K" : ""
            QQC2.TextField { id: find; placeholderText: "Search"; Layout.preferredWidth: Kirigami.Units.gridUnit * 7 }
            QQC2.ComboBox {
                id: pick
                Layout.preferredWidth: Kirigami.Units.gridUnit * 12
                textRole: "name"
                model: pg.all.filter(function (l) { return find.text === "" || l.name.toLowerCase().indexOf(find.text.toLowerCase()) >= 0 })
            }
            QQC2.Button { text: "Add"; enabled: pick.count > 0; onClicked: pg.addLayout(pick.model[pick.currentIndex].code) }
        }
    }

    Section {
        title: "Typing"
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
        title: "Extra keys"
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
}
