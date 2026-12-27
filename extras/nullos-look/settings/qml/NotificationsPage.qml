// Notifications: Do Not Disturb, where pop-ups show and for how long, and what they cover.
// Plasma keeps these in ~/.config/plasmanotifyrc and watches the file, so changes apply at once.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "Kcfg.js" as Kcfg

SettingsPage {
    id: pg
    title: "Notifications"
    property var until: null      // Date while Do Not Disturb is on, else null
    property int position: 0
    property int timeout: 5000
    property var flags: ({})
    readonly property var positions: ["Near the clock", "Top left", "Top center", "Top right", "Bottom left", "Bottom center", "Bottom right"]
    readonly property var timeouts: [3000, 5000, 10000, 15000, 30000]
    // [group, key, default, label, sub]
    readonly property var switches: [
        ["DoNotDisturb", "WhenScreensMirrored", true, "Quiet while mirroring the screen", "Turns on Do Not Disturb when you present on a second screen"],
        ["DoNotDisturb", "WhenScreenSharing", true, "Quiet while sharing the screen", ""],
        ["DoNotDisturb", "NotificationSoundsMuted", false, "No sounds during Do Not Disturb", ""],
        ["Notifications", "CriticalInDndMode", true, "Let urgent ones through", "Like a low battery, even during Do Not Disturb"],
        ["Notifications", "LowPriorityPopups", true, "Show low-priority pop-ups", "Such as a song change"],
        ["Notifications", "LowPriorityHistory", false, "Keep low-priority ones in the list", ""],
        ["Jobs", "InNotifications", true, "Show copy and download progress", ""],
        ["Badges", "InTaskManager", true, "Show counts on taskbar icons", "The number of unread messages on an app's icon"]]

    function refresh() {
        var u = Kcfg.get(nullos, "plasmanotifyrc", ["DoNotDisturb"], "Until", "").split(",").map(Number)
        var d = u.length >= 6 ? new Date(u[0], u[1] - 1, u[2], u[3], u[4], u[5]) : null
        until = d && d > new Date() ? d : null
        position = parseInt(Kcfg.get(nullos, "plasmanotifyrc", ["Notifications"], "PopupPosition", 0)) || 0
        timeout = parseInt(Kcfg.get(nullos, "plasmanotifyrc", ["Notifications"], "PopupTimeout", 5000)) || 5000
        var f = {}
        switches.forEach(function (s) { f[s[1]] = Kcfg.get(nullos, "plasmanotifyrc", [s[0]], s[1], s[2]) === "true" })
        flags = f
    }
    function write(group, key, value) { nullos.start("notif", "kwriteconfig6", Kcfg.set("plasmanotifyrc", [group], key, value, true)) }
    function quietFor(i) {          // 0 off, 1 one hour, 2 four hours, 3 until tomorrow morning, 4 until turned off
        if (i === 0) { nullos.start("notif", "kwriteconfig6", ["--file", "plasmanotifyrc", "--group", "DoNotDisturb", "--key", "Until", "--notify", "--delete"]); return }
        var d = new Date()
        if (i === 1) d = new Date(d.getTime() + 3600000)
        else if (i === 2) d = new Date(d.getTime() + 4 * 3600000)
        else if (i === 3) d = new Date(d.getFullYear(), d.getMonth(), d.getDate() + 1, 8, 0, 0)
        else d = new Date(2100, 0, 1, 0, 0, 0)
        write("DoNotDisturb", "Until", [d.getFullYear(), d.getMonth() + 1, d.getDate(), d.getHours(), d.getMinutes(), 0].join(","))
    }
    function untilText() {
        if (!until) return "Off"
        if (until.getFullYear() >= 2100) return "On until you turn it off"
        return "On until " + until.toLocaleString(Qt.locale(), until.toDateString() === new Date().toDateString() ? "h:mm ap" : "ddd h:mm ap")
    }

    Component.onCompleted: refresh()
    Connections {
        target: nullos
        function onDone(tag, code, out) { if (tag === "notif") { if (code !== 0) pg.message = out; pg.refresh() } }
    }

    Section {
        Row2 {
            label: "Do Not Disturb"
            sub: pg.untilText()
            QQC2.ComboBox {
                id: dnd
                Layout.preferredWidth: Kirigami.Units.gridUnit * 11
                model: ["Off", "For 1 hour", "For 4 hours", "Until tomorrow morning", "Until I turn it off"]
                currentIndex: !pg.until ? 0 : pg.until.getFullYear() >= 2100 ? 4 : -1
                displayText: currentIndex < 0 ? "On" : currentText
                onActivated: function (i) { pg.quietFor(i) }
            }
        }
    }
    Section {
        title: "Pop-ups"
        Row2 {
            label: "Show them"
            QQC2.ComboBox {
                Layout.preferredWidth: Kirigami.Units.gridUnit * 11
                model: pg.positions
                currentIndex: pg.position >= 0 && pg.position < pg.positions.length ? pg.position : 0
                onActivated: function (i) { pg.write("Notifications", "PopupPosition", i) }
            }
        }
        Row2 {
            label: "Hide them after"
            QQC2.ComboBox {
                Layout.preferredWidth: Kirigami.Units.gridUnit * 11
                model: pg.timeouts.map(function (t) { return (t / 1000) + " seconds" })
                currentIndex: Math.max(0, pg.timeouts.indexOf(pg.timeout))
                onActivated: function (i) { pg.write("Notifications", "PopupTimeout", pg.timeouts[i]) }
            }
        }
        Row2 {
            label: "Try it"
            QQC2.Button {
                text: "Send a test notification"
                icon.name: "preferences-desktop-notification"
                onClicked: if (!nullos.notify("This is a test", "Notifications are working.")) pg.message = "The notification service isn't running"
            }
        }
    }
    Section {
        title: "More"
        Repeater {
            model: pg.switches
            delegate: Row2 {
                required property var modelData
                label: modelData[3]
                sub: modelData[4]
                QQC2.Switch { checked: !!pg.flags[modelData[1]]; onToggled: pg.write(modelData[0], modelData[1], checked) }
            }
        }
    }
}
