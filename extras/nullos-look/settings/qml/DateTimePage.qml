// Date & Time: time zone and clock sync (timedatectl, which asks for your password where
// it needs to), and how the bar's clock shows the time.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

SettingsPage {
    id: pg
    title: "Date & Time"
    property string zone: ""
    property bool ntp: true
    property bool synced: false
    property var zones: []
    property var now: new Date()
    property int clock24: 2                // the bar clock's use24hFormat: 0 by region, 2 always 24 h
    property int seconds: 0                // showSeconds: 0 never, 2 always

    function show(key) {
        var r = nullos.read("timedatectl", ["show", "-p", key, "--value"]).trim()
        return r
    }
    function plasma(script) {
        return nullos.read("dbus-send", ["--session", "--print-reply", "--type=method_call", "--dest=org.kde.plasmashell", "/PlasmaShell",
                                         "org.kde.PlasmaShell.evaluateScript", "string:" + script]).replace(/[\s\S]*string "([\s\S]*)"\s*$/, "$1").trim()
    }
    function refresh() {
        zone = show("Timezone")
        ntp = show("NTP") === "yes"
        synced = show("NTPSynchronized") === "yes"
        if (zones.length === 0) zones = nullos.read("timedatectl", ["list-timezones"]).split("\n").filter(function (z) { return z.length > 0 })
        var c = plasma("var o = ''; panels().forEach(function (p) { p.widgets('org.kde.plasma.digitalclock').forEach(function (w) { w.currentConfigGroup = ['Appearance']; o = w.readConfig('use24hFormat', 1) + ' ' + w.readConfig('showSeconds', 0); }); }); print(o);").split(" ")
        if (c.length === 2) { clock24 = parseInt(c[0]); seconds = parseInt(c[1]) }
    }
    function setClock(key, value) {
        nullos.start("clock", "dbus-send", ["--session", "--type=method_call", "--dest=org.kde.plasmashell", "/PlasmaShell", "org.kde.PlasmaShell.evaluateScript",
            "string:panels().forEach(function (p) { p.widgets('org.kde.plasma.digitalclock').forEach(function (w) { w.currentConfigGroup = ['Appearance']; w.writeConfig('" + key + "', " + value + "); }); });"])
    }

    Component.onCompleted: refresh()
    Timer { interval: 1000; repeat: true; running: true; onTriggered: pg.now = new Date() }
    Connections {
        target: nullos
        function onDone(tag, code, out) {
            if (tag !== "time" && tag !== "clock") return
            if (code !== 0 && code !== 126) pg.message = out
            pg.refresh()
        }
    }

    RowLayout {
        spacing: Kirigami.Units.largeSpacing * 2
        Kirigami.Heading { text: pg.now.toLocaleTimeString(Qt.locale(), pg.clock24 === 2 ? "HH:mm:ss" : Locale.LongFormat); level: 1; font.family: "Null Mono" }
        QQC2.Label { text: pg.now.toLocaleDateString(Qt.locale(), Locale.LongFormat); opacity: 0.75 }
    }

    Section {
        title: "Time zone"
        RowLayout {
            Layout.fillWidth: true
            QQC2.ComboBox {
                id: tz
                Layout.fillWidth: true
                editable: true
                model: pg.zones
                currentIndex: pg.zones.indexOf(pg.zone)
                onAccepted: if (find(editText) >= 0) nullos.start("time", "timedatectl", ["set-timezone", pg.zones[find(editText)]])
                onActivated: function (i) { nullos.start("time", "timedatectl", ["set-timezone", pg.zones[i]]) }
            }
        }
        QQC2.Label { text: "Type to search, e.g. America/Chicago or Europe/Vilnius"; opacity: 0.6; font: Kirigami.Theme.smallFont }
    }

    Section {
        title: "Clock"
        Row2 {
            label: "Set the time automatically"
            sub: pg.ntp ? (pg.synced ? "In sync with internet time" : "Waiting for internet time…") : "Off: the time is set by hand"
            QQC2.Switch { checked: pg.ntp; onToggled: nullos.start("time", "timedatectl", ["set-ntp", checked ? "true" : "false"]) }
        }
        RowLayout {
            visible: !pg.ntp
            Layout.fillWidth: true
            QQC2.TextField { id: manual; Layout.fillWidth: true; placeholderText: "YYYY-MM-DD HH:MM:SS"
                text: Qt.formatDateTime(new Date(), "yyyy-MM-dd HH:mm:ss") }
            QQC2.Button {
                text: "Set"
                enabled: /^\d{4}-\d\d-\d\d \d\d:\d\d(:\d\d)?$/.test(manual.text)
                onClicked: nullos.start("time", "timedatectl", ["set-time", manual.text])
            }
        }
        Row2 {
            label: "24-hour clock on the bar"
            QQC2.Switch { checked: pg.clock24 === 2; onToggled: pg.setClock("use24hFormat", checked ? 2 : 0) }
        }
        Row2 {
            label: "Show seconds on the bar"
            QQC2.Switch { checked: pg.seconds === 2; onToggled: pg.setClock("showSeconds", checked ? 2 : 0) }
        }
    }
}
