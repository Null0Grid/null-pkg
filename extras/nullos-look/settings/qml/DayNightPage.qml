// Day-Night Cycle: when day and night are (knighttimerc, shared with night light), which
// nullos mode to use for each (Plasma switches the Global Theme; nullos-mode-sync then runs
// null-mode for the full look), and night light's warmer screen (kwinrc).
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "Kcfg.js" as Kcfg

SettingsPage {
    id: pg
    title: "Day-Night Cycle"
    property var c: ({})
    readonly property var modes: [ { id: "dark", name: "Dark" }, { id: "color", name: "Color" }, { id: "white", name: "White" } ]

    function g(file, group, key, def) { return Kcfg.get(nullos, file, group, key, def) }
    function refresh() {
        c = {
            auto: g("kdeglobals", ["KDE"], "AutomaticLookAndFeel", false) === "true",
            day: g("kdeglobals", ["KDE"], "DefaultLightLookAndFeel", "org.nullos.white.desktop"),
            night: g("kdeglobals", ["KDE"], "DefaultDarkLookAndFeel", "org.nullos.dark.desktop"),
            source: g("knighttimerc", ["General"], "Source", "Location"),
            autoLoc: g("knighttimerc", ["Location"], "Automatic", true) === "true",
            lat: g("knighttimerc", ["Location"], "Latitude", 0),
            lon: g("knighttimerc", ["Location"], "Longitude", 0),
            sunrise: g("knighttimerc", ["Times"], "SunriseStart", "06:00:00").slice(0, 5),
            sunset: g("knighttimerc", ["Times"], "SunsetStart", "18:00:00").slice(0, 5),
            nl: g("kwinrc", ["NightColor"], "Active", false) === "true",
            nlMode: g("kwinrc", ["NightColor"], "Mode", "DarkLight"),
            warmth: parseInt(g("kwinrc", ["NightColor"], "NightTemperature", 4500))
        }
    }
    function write(tag, file, group, key, value) { nullos.start(tag, "kwriteconfig6", Kcfg.set(file, group, key, value, true)) }
    function modeIndex(pkg) { for (var i = 0; i < modes.length; i++) if (pkg === "org.nullos." + modes[i].id + ".desktop") return i; return -1 }

    Component.onCompleted: refresh()
    Connections {
        target: nullos
        function onDone(tag, code, out) {
            if (tag === "dn") { if (code !== 0) pg.message = out; pg.refresh() }
            else if (tag === "nl") {   // KWin rereads its config when told
                if (code !== 0) pg.message = out
                nullos.start("kwin", "dbus-send", ["--session", "--type=method_call", "--dest=org.kde.KWin", "/KWin", "org.kde.KWin.reconfigure"])
                pg.refresh()
            }
        }
    }

    Section {
        title: "Mode"
        Row2 {
            label: "Switch mode for day and night"
            sub: "Changes the whole look at sunrise and sunset"
            QQC2.Switch { checked: !!pg.c.auto; onToggled: pg.write("dn", "kdeglobals", ["KDE"], "AutomaticLookAndFeel", checked) }
        }
        Row2 {
            label: "Daytime"
            enabled: !!pg.c.auto
            QQC2.ComboBox {
                Layout.preferredWidth: Kirigami.Units.gridUnit * 10
                model: pg.modes.map(function (m) { return m.name })
                currentIndex: pg.modeIndex(pg.c.day)
                onActivated: function (i) { pg.write("dn", "kdeglobals", ["KDE"], "DefaultLightLookAndFeel", "org.nullos." + pg.modes[i].id + ".desktop") }
            }
        }
        Row2 {
            label: "Night"
            enabled: !!pg.c.auto
            QQC2.ComboBox {
                Layout.preferredWidth: Kirigami.Units.gridUnit * 10
                model: pg.modes.map(function (m) { return m.name })
                currentIndex: pg.modeIndex(pg.c.night)
                onActivated: function (i) { pg.write("dn", "kdeglobals", ["KDE"], "DefaultDarkLookAndFeel", "org.nullos." + pg.modes[i].id + ".desktop") }
            }
        }
    }

    Section {
        title: "When is night?"
        QQC2.ButtonGroup { id: src }
        QQC2.RadioButton {
            text: "Sunset to sunrise where I am"
            checked: pg.c.source !== "Times"
            QQC2.ButtonGroup.group: src
            onClicked: pg.write("dn", "knighttimerc", ["General"], "Source", "Location")
        }
        RowLayout {
            visible: pg.c.source !== "Times"
            Layout.leftMargin: Kirigami.Units.gridUnit * 1.5
            QQC2.CheckBox { text: "Find my location automatically"; checked: !!pg.c.autoLoc
                onToggled: pg.write("dn", "knighttimerc", ["Location"], "Automatic", checked) }
        }
        RowLayout {
            visible: pg.c.source !== "Times" && !pg.c.autoLoc
            Layout.leftMargin: Kirigami.Units.gridUnit * 1.5
            QQC2.Label { text: "Latitude" }
            QQC2.TextField { id: lat; text: pg.c.lat || "0"; Layout.preferredWidth: Kirigami.Units.gridUnit * 5; validator: DoubleValidator { bottom: -90; top: 90 } }
            QQC2.Label { text: "Longitude" }
            QQC2.TextField { id: lon; text: pg.c.lon || "0"; Layout.preferredWidth: Kirigami.Units.gridUnit * 5; validator: DoubleValidator { bottom: -180; top: 180 } }
            QQC2.Button { text: "Save"; enabled: lat.acceptableInput && lon.acceptableInput
                onClicked: { pg.write("dn", "knighttimerc", ["Location"], "Latitude", lat.text); pg.write("dn", "knighttimerc", ["Location"], "Longitude", lon.text) } }
        }
        QQC2.RadioButton {
            text: "At set times"
            checked: pg.c.source === "Times"
            QQC2.ButtonGroup.group: src
            onClicked: pg.write("dn", "knighttimerc", ["General"], "Source", "Times")
        }
        RowLayout {
            visible: pg.c.source === "Times"
            Layout.leftMargin: Kirigami.Units.gridUnit * 1.5
            QQC2.Label { text: "Day starts" }
            QQC2.TextField { id: rise; text: pg.c.sunrise || "06:00"; Layout.preferredWidth: Kirigami.Units.gridUnit * 4; inputMask: "99:99"; font.family: "Null Mono" }
            QQC2.Label { text: "Night starts" }
            QQC2.TextField { id: set_; text: pg.c.sunset || "18:00"; Layout.preferredWidth: Kirigami.Units.gridUnit * 4; inputMask: "99:99"; font.family: "Null Mono" }
            QQC2.Button {
                text: "Save"
                readonly property bool ok: /^([01]\d|2[0-3]):[0-5]\d$/.test(rise.text) && /^([01]\d|2[0-3]):[0-5]\d$/.test(set_.text)
                enabled: ok
                onClicked: { pg.write("dn", "knighttimerc", ["Times"], "SunriseStart", rise.text + ":00"); pg.write("dn", "knighttimerc", ["Times"], "SunsetStart", set_.text + ":00") }
            }
        }
    }

    Section {
        title: "Night light"
        Row2 {
            label: "Night light"
            sub: "Warmer colours on the screen, easier on the eyes at night"
            QQC2.Switch { checked: !!pg.c.nl; onToggled: pg.write("nl", "kwinrc", ["NightColor"], "Active", checked) }
        }
        Row2 {
            label: "When"
            enabled: !!pg.c.nl
            QQC2.ComboBox {
                Layout.preferredWidth: Kirigami.Units.gridUnit * 10
                model: ["At night", "All the time"]
                currentIndex: pg.c.nlMode === "Constant" ? 1 : 0
                onActivated: function (i) { pg.write("nl", "kwinrc", ["NightColor"], "Mode", i === 1 ? "Constant" : "DarkLight") }
            }
        }
        Row2 {
            label: "Warmth"
            enabled: !!pg.c.nl
            QQC2.Label { text: "Warm"; opacity: 0.6 }
            QQC2.Slider {
                id: warm
                Layout.preferredWidth: Kirigami.Units.gridUnit * 10
                from: 2500; to: 6000; stepSize: 100
                value: pg.c.warmth || 4500
                onPressedChanged: if (!pressed) pg.write("nl", "kwinrc", ["NightColor"], "NightTemperature", Math.round(value))
            }
            QQC2.Label { text: "Cool"; opacity: 0.6 }
            QQC2.Label { text: Math.round(warm.value) + " K"; font.family: "Null Mono"; Layout.preferredWidth: Kirigami.Units.gridUnit * 3 }
        }
    }
}
