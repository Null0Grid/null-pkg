// Screen Locking: when the screen locks and how long you get back in without the password.
// Plasma's screen locker reads ~/.config/kscreenlockerrc; it reloads when told over D-Bus.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

SettingsPage {
    id: pg
    title: "Screen Locking"
    property bool autolock: true
    property int timeout: 5           // minutes
    property bool onResume: true
    property int grace: 5             // seconds
    readonly property var timeouts: [1, 2, 3, 5, 10, 15, 30, 60]
    readonly property var graces: [0, 5, 10, 30, 60, 300]

    function get(key, fallback) {
        var v = nullos.read("kreadconfig6", ["--file", "kscreenlockerrc", "--group", "Daemon", "--key", key, "--default", String(fallback)]).trim()
        return v === "" ? String(fallback) : v
    }
    function refresh() {
        autolock = get("Autolock", true) === "true"
        timeout = parseInt(get("Timeout", 5)) || 5
        onResume = get("LockOnResume", true) === "true"
        grace = parseInt(get("LockGrace", 5))
    }
    function set(key, value) {
        nullos.start("lockcfg", "sh", ["-c", "kwriteconfig6 --file kscreenlockerrc --group Daemon --key \"$1\" \"$2\" && "
            + "dbus-send --session --type=method_call --dest=org.freedesktop.ScreenSaver /ScreenSaver org.kde.screensaver.configure", "sh", key, String(value)])
    }
    function minutes(m) { return m >= 60 ? (m / 60) + " hour" : m + (m === 1 ? " minute" : " minutes") }
    function seconds(s) { return s === 0 ? "Right away" : s >= 60 ? (s / 60) + (s === 60 ? " minute" : " minutes") : s + " seconds" }

    Component.onCompleted: refresh()
    Connections {
        target: nullos
        function onDone(tag, code, out) {
            if (tag === "lockcfg") { if (code !== 0) pg.message = out; pg.refresh() }
            else if (tag === "locknow" && code !== 0) pg.message = out
        }
    }

    Section {
        Row2 {
            label: "Lock the screen automatically"
            sub: "When you haven't touched the computer for a while"
            QQC2.Switch { checked: pg.autolock; onToggled: pg.set("Autolock", checked) }
        }
        Row2 {
            label: "Lock after"
            enabled: pg.autolock
            QQC2.ComboBox {
                Layout.preferredWidth: Kirigami.Units.gridUnit * 10
                model: pg.timeouts.map(pg.minutes)
                currentIndex: Math.max(0, pg.timeouts.indexOf(pg.timeout))
                onActivated: function (i) { pg.set("Timeout", pg.timeouts[i]) }
            }
        }
        Row2 {
            label: "Lock when waking from sleep"
            QQC2.Switch { checked: pg.onResume; onToggled: pg.set("LockOnResume", checked) }
        }
        Row2 {
            label: "Get back in without the password"
            sub: "For this long after the screen locks by itself"
            QQC2.ComboBox {
                Layout.preferredWidth: Kirigami.Units.gridUnit * 10
                model: pg.graces.map(pg.seconds)
                currentIndex: Math.max(0, pg.graces.indexOf(pg.grace))
                onActivated: function (i) { pg.set("LockGrace", pg.graces[i]) }
            }
        }
    }
    Section {
        Row2 {
            label: "Lock now"
            sub: "Shortcut: Meta+L"
            QQC2.Button { text: "Lock"; icon.name: "system-lock-screen"; onClicked: nullos.start("locknow", "loginctl", ["lock-session"]) }
        }
    }
}
