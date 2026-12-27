// Power Management: the screen, sleep, the power button and the lid, on mains power and on
// battery (PowerDevil reads ~/.config/powerdevilrc and reloads when told over D-Bus).
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "Kcfg.js" as Kcfg

SettingsPage {
    id: pg
    title: "Power Management"
    property bool hasBattery: false
    property bool hasLid: false
    property string battery: ""
    property string profile: "AC"
    property var c: ({})

    readonly property var times: [0, 60, 120, 300, 600, 900, 1800, 3600]   // seconds; 0 = never
    readonly property var actions: [ { v: 16, name: "Ask what to do" }, { v: 1, name: "Sleep" }, { v: 2, name: "Hibernate" },
                                     { v: 8, name: "Shut down" }, { v: 32, name: "Lock the screen" }, { v: 64, name: "Turn off the screen" },
                                     { v: 0, name: "Do nothing" } ]
    // PowerDevil's own defaults, for keys that were never saved
    readonly property var defaults: ({
        AC:      { dim: 300, off: 600, sleep: 0,   button: 16, lid: 1 },
        Battery: { dim: 120, off: 300, sleep: 600, button: 16, lid: 1 } })

    function tlabel(s) { return s === 0 ? "Never" : s < 3600 ? (s / 60) + (s === 60 ? " minute" : " minutes") : "1 hour" }
    function refresh() {
        var bats = nullos.read("sh", ["-c", "for b in /sys/class/power_supply/BAT*; do [ -e \"$b\" ] && echo \"$(cat $b/capacity)% $(cat $b/status)\"; done"]).trim()
        hasBattery = bats !== ""; battery = bats.split("\n")[0]
        hasLid = nullos.read("sh", ["-c", "ls /proc/acpi/button/lid 2>/dev/null"]).trim() !== ""
        if (!hasBattery) profile = "AC"
        var d = defaults[profile], p = profile
        function get(group, key, def) { return Kcfg.get(nullos, "powerdevilrc", [p, group], key, def) }
        c = {
            dim: get("Display", "DimDisplayWhenIdle", d.dim > 0) === "true" ? parseInt(get("Display", "DimDisplayIdleTimeoutSec", d.dim)) : 0,
            off: get("Display", "TurnOffDisplayWhenIdle", d.off > 0) === "true" ? parseInt(get("Display", "TurnOffDisplayIdleTimeoutSec", d.off)) : 0,
            sleep: parseInt(get("SuspendAndShutdown", "AutoSuspendAction", d.sleep > 0 ? 1 : 0)) === 1 ? parseInt(get("SuspendAndShutdown", "AutoSuspendIdleTimeoutSec", d.sleep || 900)) : 0,
            button: parseInt(get("SuspendAndShutdown", "PowerButtonAction", d.button)),
            lid: parseInt(get("SuspendAndShutdown", "LidAction", d.lid))
        }
    }
    // several keys at once, then one reload
    function save(pairs) {
        var cmd = pairs.map(function (p) {
            return "kwriteconfig6 --file powerdevilrc --group " + pg.profile + " --group " + p[0] + " --key " + p[1] + (typeof p[2] === "boolean" ? " --type bool " : " ") + p[2]
        }).join(" && ")
        nullos.start("power", "sh", ["-c", cmd + " && dbus-send --session --type=method_call --dest=org.kde.Solid.PowerManagement /org/kde/Solid/PowerManagement org.kde.Solid.PowerManagement.refreshStatus"])
    }
    function idx(list, v) { var i = list.indexOf(v); return i < 0 ? 0 : i }
    function aidx(v) { for (var i = 0; i < actions.length; i++) if (actions[i].v === v) return i; return 0 }

    onProfileChanged: refresh()
    Component.onCompleted: refresh()
    Connections {
        target: nullos
        function onDone(tag, code, out) { if (tag !== "power") return; if (code !== 0) pg.message = out; pg.refresh() }
    }

    Section {
        visible: pg.hasBattery
        Row2 {
            label: "Battery"
            sub: pg.battery
            QQC2.TabBar {
                QQC2.TabButton { text: "Plugged in"; checked: pg.profile === "AC"; onClicked: pg.profile = "AC"; width: implicitWidth }
                QQC2.TabButton { text: "On battery"; checked: pg.profile === "Battery"; onClicked: pg.profile = "Battery"; width: implicitWidth }
            }
        }
    }

    Section {
        title: "Screen"
        Row2 {
            label: "Dim the screen after"
            QQC2.ComboBox { Layout.preferredWidth: Kirigami.Units.gridUnit * 10; model: pg.times.map(pg.tlabel); currentIndex: pg.idx(pg.times, pg.c.dim)
                onActivated: function (i) { var t = pg.times[i]; pg.save(t ? [["Display", "DimDisplayWhenIdle", true], ["Display", "DimDisplayIdleTimeoutSec", t]] : [["Display", "DimDisplayWhenIdle", false]]) } }
        }
        Row2 {
            label: "Turn off the screen after"
            QQC2.ComboBox { Layout.preferredWidth: Kirigami.Units.gridUnit * 10; model: pg.times.map(pg.tlabel); currentIndex: pg.idx(pg.times, pg.c.off)
                onActivated: function (i) { var t = pg.times[i]; pg.save(t ? [["Display", "TurnOffDisplayWhenIdle", true], ["Display", "TurnOffDisplayIdleTimeoutSec", t]] : [["Display", "TurnOffDisplayWhenIdle", false]]) } }
        }
    }

    Section {
        title: "Sleep and buttons"
        Row2 {
            label: "Sleep after"
            QQC2.ComboBox { Layout.preferredWidth: Kirigami.Units.gridUnit * 10; model: pg.times.map(pg.tlabel); currentIndex: pg.idx(pg.times, pg.c.sleep)
                onActivated: function (i) { var t = pg.times[i]; pg.save(t ? [["SuspendAndShutdown", "AutoSuspendAction", 1], ["SuspendAndShutdown", "AutoSuspendIdleTimeoutSec", t]] : [["SuspendAndShutdown", "AutoSuspendAction", 0]]) } }
        }
        Row2 {
            label: "When the power button is pressed"
            QQC2.ComboBox { Layout.preferredWidth: Kirigami.Units.gridUnit * 10; model: pg.actions.map(function (a) { return a.name }); currentIndex: pg.aidx(pg.c.button)
                onActivated: function (i) { pg.save([["SuspendAndShutdown", "PowerButtonAction", pg.actions[i].v]]) } }
        }
        Row2 {
            label: "When the lid is closed"
            visible: pg.hasLid
            QQC2.ComboBox { Layout.preferredWidth: Kirigami.Units.gridUnit * 10; model: pg.actions.map(function (a) { return a.name }); currentIndex: pg.aidx(pg.c.lid)
                onActivated: function (i) { pg.save([["SuspendAndShutdown", "LidAction", pg.actions[i].v]]) } }
        }
    }
}
