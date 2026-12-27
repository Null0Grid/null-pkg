// Accessibility: seeing (text and cursor size, zoom, colors, animations), typing (sticky, slow and
// bounce keys) and hearing (visual bell), plus the screen reader if Orca is installed.
// kdeglobals, kcminputrc and kaccessrc are watched by Plasma and KWin; kwinrc effects need
// KWin to reconfigure.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "Kcfg.js" as Kcfg

SettingsPage {
    id: pg
    title: "Accessibility"
    property string mainFont: "Noto Sans,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
    property int cursor: 24
    property real anim: 1
    property var flags: ({})
    property int cbMode: 0
    readonly property var textSizes: [[10, "Normal"], [12, "Large"], [14, "Larger"], [16, "Largest"]]
    readonly property var cursors: [[24, "Normal"], [32, "Large"], [48, "Larger"], [64, "Largest"]]
    readonly property var anims: [[1, "Normal"], [0.5, "Faster"], [0, "Off"]]
    readonly property bool hasOrca: nullos.exists("/usr/bin/orca")
    // [file, group, key, default, label, sub, kwin effect?]
    readonly property var seeing: [
        ["kwinrc", "Plugins", "zoomEnabled", true, "Zoom", "Meta+= and Meta+- zoom in and out, Meta+0 goes back", true],
        ["kwinrc", "Plugins", "invertEnabled", false, "Allow inverting colors", "Meta+Ctrl+I flips the screen's colors, again to undo", true],
        ["kwinrc", "Plugins", "colorblindnesscorrectionEnabled", false, "Color filter for color blindness", "Makes colors easier to tell apart", true]]
    readonly property var typing: [
        ["kaccessrc", "Keyboard", "StickyKeys", false, "Sticky keys", "Press Ctrl, Alt or Shift, let go, then the next key, instead of holding both"],
        ["kaccessrc", "Keyboard", "SlowKeys", false, "Slow keys", "A key counts only if you hold it a moment"],
        ["kaccessrc", "Keyboard", "BounceKeys", false, "Bounce keys", "Ignore a key pressed twice by accident"]]
    readonly property var hearing: [
        ["kaccessrc", "Bell", "VisibleBell", false, "Flash the screen for alerts", "Instead of the beep only"]]

    function sizeOf(f) { return parseInt(f.split(",")[1]) || 10 }
    function refresh() {
        mainFont = Kcfg.get(nullos, "kdeglobals", ["General"], "font", "Noto Sans,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1")
        cursor = parseInt(Kcfg.get(nullos, "kcminputrc", ["Mouse"], "cursorSize", 24)) || 24
        anim = parseFloat(Kcfg.get(nullos, "kdeglobals", ["KDE"], "AnimationDurationFactor", 1))
        if (isNaN(anim)) anim = 1
        var o = {}
        seeing.concat(typing, hearing).forEach(function (s) { o[s[2]] = Kcfg.get(nullos, s[0], [s[1]], s[2], s[3]) === "true" })
        o.screenReader = Kcfg.get(nullos, "kaccessrc", ["ScreenReader"], "Enabled", false) === "true"
        flags = o
        cbMode = parseInt(Kcfg.get(nullos, "kwinrc", ["Effect-colorblindnesscorrection"], "Mode", 0)) || 0
    }
    function write(file, group, key, value, kwin) {
        var cmd = "kwriteconfig6 --file \"$1\" --group \"$2\" --key \"$3\" --notify " + (typeof value === "boolean" ? "--type bool " : "") + "\"$4\""
        if (kwin) cmd += " && dbus-send --session --type=method_call --dest=org.kde.KWin /KWin org.kde.KWin.reconfigure"
        nullos.start("a11y", "sh", ["-c", cmd, "sh", file, group, key, String(value)])
    }
    // the same font with a new size, for the main, menu and toolbar fonts
    function setTextSize(pt) {
        var cmd = [], args = []
        ;["font", "menuFont", "toolBarFont"].forEach(function (k, i) {
            var f = Kcfg.get(nullos, "kdeglobals", ["General"], k, pg.mainFont).split(",")
            f[1] = String(pt)
            cmd.push("kwriteconfig6 --file kdeglobals --group General --key " + k + " --notify \"$" + (i + 1) + "\"")
            args.push(f.join(","))
        })
        var small = Kcfg.get(nullos, "kdeglobals", ["General"], "smallestReadableFont", pg.mainFont).split(",")
        small[1] = String(pt - 2)
        cmd.push("kwriteconfig6 --file kdeglobals --group General --key smallestReadableFont --notify \"$4\"")
        args.push(small.join(","))
        nullos.start("a11y", "sh", ["-c", cmd.join(" && "), "sh"].concat(args))
    }
    function indexIn(pairs, v) { for (var i = 0; i < pairs.length; i++) if (pairs[i][0] === v) return i; return -1 }

    Component.onCompleted: refresh()
    Connections {
        target: nullos
        function onDone(tag, code, out) { if (tag === "a11y") { if (code !== 0) pg.message = out; pg.refresh() } }
    }

    Section {
        title: "Seeing"
        Row2 {
            label: "Text size"
            sub: "Apps that are open now update when you reopen them"
            QQC2.ComboBox {
                Layout.preferredWidth: Kirigami.Units.gridUnit * 10
                model: pg.textSizes.map(function (t) { return t[1] })
                currentIndex: pg.indexIn(pg.textSizes, pg.sizeOf(pg.mainFont))
                displayText: currentIndex < 0 ? pg.sizeOf(pg.mainFont) + " pt" : currentText
                onActivated: function (i) { pg.setTextSize(pg.textSizes[i][0]) }
            }
        }
        Row2 {
            label: "Pointer size"
            QQC2.ComboBox {
                Layout.preferredWidth: Kirigami.Units.gridUnit * 10
                model: pg.cursors.map(function (t) { return t[1] })
                currentIndex: pg.indexIn(pg.cursors, pg.cursor)
                displayText: currentIndex < 0 ? pg.cursor + " px" : currentText
                onActivated: function (i) { pg.write("kcminputrc", "Mouse", "cursorSize", pg.cursors[i][0], false) }
            }
        }
        Row2 {
            label: "Animations"
            sub: "Off helps with motion sickness, and feels quicker"
            QQC2.ComboBox {
                Layout.preferredWidth: Kirigami.Units.gridUnit * 10
                model: pg.anims.map(function (t) { return t[1] })
                currentIndex: Math.max(0, pg.indexIn(pg.anims, pg.anim))
                onActivated: function (i) { pg.write("kdeglobals", "KDE", "AnimationDurationFactor", pg.anims[i][0], false) }
            }
        }
        Repeater {
            model: pg.seeing
            delegate: Row2 {
                required property var modelData
                label: modelData[4]
                sub: modelData[5]
                QQC2.Switch { checked: !!pg.flags[modelData[2]]; onToggled: pg.write(modelData[0], modelData[1], modelData[2], checked, modelData[6]) }
            }
        }
        Row2 {
            label: "Filter for"
            visible: !!pg.flags.colorblindnesscorrectionEnabled
            QQC2.ComboBox {
                Layout.preferredWidth: Kirigami.Units.gridUnit * 10
                model: ["Red-weak (protanopia)", "Green-weak (deuteranopia)", "Blue-weak (tritanopia)"]
                currentIndex: pg.cbMode >= 0 && pg.cbMode <= 2 ? pg.cbMode : 0
                onActivated: function (i) { pg.write("kwinrc", "Effect-colorblindnesscorrection", "Mode", i, true) }
            }
        }
        Row2 {
            label: "Screen reader"
            sub: pg.hasOrca ? "Orca reads out what's on the screen. Meta+Alt+S turns it on and off" : "Needs Orca, which isn't installed"
            enabled: pg.hasOrca
            QQC2.Switch { checked: !!pg.flags.screenReader; onToggled: pg.write("kaccessrc", "ScreenReader", "Enabled", checked, false) }
        }
    }
    Section {
        title: "Typing"
        Repeater {
            model: pg.typing
            delegate: Row2 {
                required property var modelData
                label: modelData[4]
                sub: modelData[5]
                QQC2.Switch { checked: !!pg.flags[modelData[2]]; onToggled: pg.write(modelData[0], modelData[1], modelData[2], checked, false) }
            }
        }
    }
    Section {
        title: "Hearing"
        Repeater {
            model: pg.hearing
            delegate: Row2 {
                required property var modelData
                label: modelData[4]
                sub: modelData[5]
                QQC2.Switch { checked: !!pg.flags[modelData[2]]; onToggled: pg.write(modelData[0], modelData[1], modelData[2], checked, false) }
            }
        }
    }
}
