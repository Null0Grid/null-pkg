// Region & Language: the display language and the formats for numbers, dates, money,
// measurements and paper. Plasma reads ~/.config/plasma-localerc when you sign in.
// Only locales built on this machine (locale -a) work; "Add a region" builds more (localedef).
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "Kcfg.js" as Kcfg

SettingsPage {
    id: pg
    title: "Region & Language"
    note: "Changes here take effect the next time you sign in."
    property var locales: []              // [{code: "en_US", value: "en_US.UTF-8", label}]
    property var sources: []              // locales glibc can build
    property var cur: ({})
    property bool changed: false

    readonly property var formats: [
        { key: "LANG",           name: "Region",       sub: "Everything below that isn't set on its own" },
        { key: "LC_NUMERIC",     name: "Numbers",      sample: function (l) { return Number(1234567.89).toLocaleString(l, "f", 2) } },
        { key: "LC_TIME",        name: "Dates and times", sample: function (l) { return new Date().toLocaleString(l, Locale.ShortFormat) } },
        { key: "LC_MONETARY",    name: "Currency",     sample: function (l) { return Number(1234.5).toLocaleCurrencyString(l) } },
        { key: "LC_MEASUREMENT", name: "Measurement",  sample: function (l) { return l.measurementSystem === Locale.MetricSystem ? "Metric" : "Imperial" } },
        { key: "LC_PAPER",       name: "Paper size",   sample: function (l) { return l.measurementSystem === Locale.MetricSystem ? "A4" : "Letter" } }
    ]

    function label(code) {
        var l = Qt.locale(code)
        var lang = l.nativeLanguageName || code, place = l.nativeTerritoryName || l.nativeCountryName || ""
        return lang.charAt(0).toUpperCase() + lang.slice(1) + (place ? " (" + place + ")" : "") + "  ·  " + code
    }
    function refresh() {
        var seen = {}, list = []
        nullos.read("locale", ["-a"]).split("\n").forEach(function (l) {
            var m = l.trim().match(/^([a-z]{2,3}_[A-Z]{2})(@\w+)?\.(utf8|UTF-8)$/)
            if (!m || seen[m[1]]) return
            seen[m[1]] = true
            list.push({ code: m[1], value: m[1] + ".UTF-8", label: label(m[1]) })
        })
        locales = list.sort(function (a, b) { return a.label.localeCompare(b.label) })
        sources = nullos.read("ls", ["/usr/share/i18n/locales"]).split("\n")
            .filter(function (f) { return /^[a-z]{2,3}_[A-Z]{2}$/.test(f) && !seen[f] })
            .map(function (f) { return { code: f, label: label(f) } })
            .sort(function (a, b) { return a.label.localeCompare(b.label) })
        var c = {}
        var envLang = (nullos.read("sh", ["-c", "echo $LANG"]).trim() || "en_US.UTF-8")
        formats.forEach(function (f) { c[f.key] = Kcfg.get(nullos, "plasma-localerc", ["Formats"], f.key, f.key === "LANG" ? envLang : "") })
        c.LANGUAGE = Kcfg.get(nullos, "plasma-localerc", ["Translations"], "LANGUAGE", c.LANG.split(".")[0]).split(":")[0]
        cur = c
    }
    function indexOf(value) {
        var code = (value || "").split(".")[0]
        for (var i = 0; i < locales.length; i++) if (locales[i].code === code) return i
        return -1
    }

    Component.onCompleted: refresh()
    Connections {
        target: nullos
        function onDone(tag, code, out) {
            if (tag === "region") { if (code !== 0) pg.message = out; else pg.changed = true; pg.refresh() }
            else if (tag === "localedef") { if (code !== 0 && code !== 126) pg.message = out; pg.refresh() }
        }
    }

    Kirigami.InlineMessage {
        Layout.fillWidth: true
        visible: pg.changed
        type: Kirigami.MessageType.Information
        text: "Sign out and back in to use the new settings."
        actions: [ Kirigami.Action { text: "Sign out now"; icon.name: "system-log-out"
            onTriggered: nullos.start("logout", "dbus-send", ["--session", "--type=method_call", "--dest=org.kde.Shutdown", "/Shutdown", "org.kde.Shutdown.logout"]) } ]
    }

    Section {
        title: "Language"
        Row2 {
            label: "Display language"
            sub: "Menus and apps, where they have a translation"
            QQC2.ComboBox {
                Layout.preferredWidth: Kirigami.Units.gridUnit * 18
                model: pg.locales.map(function (l) { return l.label })
                currentIndex: pg.indexOf(pg.cur.LANGUAGE)
                onActivated: function (i) { nullos.start("region", "kwriteconfig6", Kcfg.set("plasma-localerc", ["Translations"], "LANGUAGE", pg.locales[i].code)) }
            }
        }
    }

    Section {
        title: "Formats"
        Repeater {
            model: pg.formats
            delegate: Row2 {
                required property var modelData
                readonly property string value: pg.cur[modelData.key] || ""
                label: modelData.name
                sub: modelData.sample ? "Looks like: " + modelData.sample(Qt.locale((value || pg.cur.LANG || "en_US").split(".")[0])) : modelData.sub
                QQC2.ComboBox {
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 18
                    model: (modelData.key === "LANG" ? [] : ["Same as Region"]).concat(pg.locales.map(function (l) { return l.label }))
                    currentIndex: modelData.key === "LANG" ? pg.indexOf(value) : (value ? pg.indexOf(value) + 1 : 0)
                    onActivated: function (i) {
                        var v = modelData.key === "LANG" ? pg.locales[i].value : (i === 0 ? "" : pg.locales[i - 1].value)
                        nullos.start("region", "kwriteconfig6", v === "" ? ["--file", "plasma-localerc", "--group", "Formats", "--key", modelData.key, "--delete"]
                                                                       : Kcfg.set("plasma-localerc", ["Formats"], modelData.key, v))
                    }
                }
            }
        }
    }

    Section {
        title: "Add a region"
        visible: pg.sources.length > 0
        QQC2.Label {
            Layout.fillWidth: true; wrapMode: Text.WordWrap; opacity: 0.7
            text: "nullos only has the regions built for it. Pick another to build it (takes a few seconds and asks for your password)."
        }
        RowLayout {
            Layout.fillWidth: true
            QQC2.ComboBox { id: src; Layout.fillWidth: true; model: pg.sources.map(function (s) { return s.label }) }
            QQC2.Button {
                text: "Add"
                enabled: src.currentIndex >= 0
                onClicked: { var c = pg.sources[src.currentIndex].code
                    nullos.start("localedef", "pkexec", ["/usr/bin/localedef", "-i", c, "-f", "UTF-8", c + ".UTF-8"]) }
            }
        }
    }
}
