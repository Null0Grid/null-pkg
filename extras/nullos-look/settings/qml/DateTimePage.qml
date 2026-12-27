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
    property string offset: ""             // e.g. +0200
    property var places: []                // city lookup results
    property bool looking: false
    property bool offline: false           // the lookup couldn't reach the internet
    property bool showMap: false
    property string mapPick: ""            // a zone clicked on the map, waiting for "Use"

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
        offset = nullos.read("date", ["+%z"]).trim()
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

    // Look the city up online (Open-Meteo's free geocoder: only the typed name is sent);
    // each match comes with its IANA time zone
    function lookup(city) {
        if (!city.trim() || looking) return
        looking = true; places = []
        nullos.start("geo", "curl", ["-fsS", "--max-time", "8",
            "https://geocoding-api.open-meteo.com/v1/search?count=6&language=en&format=json&name=" + encodeURIComponent(city.trim())])
    }
    function setZone(z) { if (z && z !== zone) nullos.start("time", "timedatectl", ["set-timezone", z]) }
    function utc(o) { return o ? "UTC" + o.slice(0, 3) + (o.slice(3) === "00" ? "" : ":" + o.slice(3)) : "" }

    Component.onCompleted: {
        refresh()
        // no internet: open the map straight away
        offline = nullos.read("nmcli", ["networking", "connectivity"]).trim() !== "full"
        showMap = offline
    }
    Timer { interval: 1000; repeat: true; running: true; onTriggered: pg.now = new Date() }
    Connections {
        target: nullos
        function onDone(tag, code, out) {
            if (tag === "geo") {
                pg.looking = false
                var r = null
                try { r = JSON.parse(out) } catch (e) {}
                if (code !== 0 || !r) { pg.offline = true; pg.showMap = true; return }
                pg.offline = false
                pg.places = (r.results || []).filter(function (p) { return p.timezone })
                if (pg.places.length === 0) pg.message = "No place called that. Try the nearest bigger city, or pick on the map."
                return
            }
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
        Row2 {
            label: pg.zone.replace(/_/g, " ")
            sub: pg.utc(pg.offset)
            Kirigami.Icon { source: "preferences-system-time"; Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium; Layout.preferredHeight: Layout.preferredWidth }
        }
        // ---- by city (online)
        RowLayout {
            Layout.fillWidth: true
            QQC2.TextField {
                id: city
                Layout.fillWidth: true
                placeholderText: "Your city, e.g. Vilnius or Junction City"
                onAccepted: pg.lookup(text)
            }
            QQC2.Button { text: "Find"; icon.name: "edit-find"; enabled: city.text.trim().length > 1 && !pg.looking; onClicked: pg.lookup(city.text) }
            QQC2.BusyIndicator { visible: pg.looking; running: visible; Layout.preferredHeight: Kirigami.Units.iconSizes.medium }
        }
        Repeater {
            model: pg.places
            delegate: Row2 {
                required property var modelData
                label: [modelData.name, modelData.admin1, modelData.country].filter(function (t, i, a) { return t && a.indexOf(t) === i }).join(", ")
                sub: modelData.timezone.replace(/_/g, " ")
                QQC2.Button {
                    text: modelData.timezone === pg.zone ? "In use" : "Use this"
                    enabled: modelData.timezone !== pg.zone
                    onClicked: { pg.setZone(modelData.timezone); pg.places = []; city.text = "" }
                }
            }
        }
        QQC2.Label {
            visible: pg.offline
            Layout.fillWidth: true; wrapMode: Text.WordWrap
            text: "No internet right now, so the city can't be looked up. Click near where you are on the map instead."
            color: Kirigami.Theme.neutralTextColor
        }

        // ---- on the map (works offline)
        QQC2.Button {
            flat: true
            text: pg.showMap ? "Hide the map" : "Pick on a map"
            icon.name: "globe"
            onClicked: pg.showMap = !pg.showMap
        }
        TimeZoneMap {
            id: map
            visible: pg.showMap
            Layout.fillWidth: true
            selected: pg.mapPick || pg.zone
            onPicked: function (z) { pg.mapPick = z }
        }
        RowLayout {
            visible: pg.showMap && pg.mapPick !== "" && pg.mapPick !== pg.zone
            Layout.fillWidth: true
            QQC2.Label { text: pg.mapPick.replace(/_/g, " "); font.bold: true; Layout.fillWidth: true }
            QQC2.Button { text: "Use this time zone"; highlighted: true; onClicked: { pg.setZone(pg.mapPick); pg.mapPick = "" } }
            QQC2.Button { text: "Cancel"; onClicked: pg.mapPick = "" }
        }

        // ---- the full list, for anyone who knows the name
        QQC2.Label { text: "Or choose from the list"; opacity: 0.6; font: Kirigami.Theme.smallFont; Layout.topMargin: Kirigami.Units.smallSpacing }
        QQC2.ComboBox {
            id: tz
            Layout.fillWidth: true
            editable: true
            model: pg.zones
            currentIndex: pg.zones.indexOf(pg.zone)
            onAccepted: if (find(editText) >= 0) pg.setZone(pg.zones[find(editText)])
            onActivated: function (i) { pg.setZone(pg.zones[i]) }
        }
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
