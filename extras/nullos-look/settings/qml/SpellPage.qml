// Spell Check: the language KDE apps check in, and how (Sonnet, with aspell's dictionaries).
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

SettingsPage {
    id: pg
    title: "Spell Check"
    property var dicts: []
    property int rev: 0                   // bumps after a change, to re-read the settings

    function bool(key, fallback) { pg.rev; var v = nullos.sonnetGet(key, fallback); return v === true || v === "true" }
    function refresh() {
        dicts = nullos.read("aspell", ["dump", "dicts"]).split("\n").map(function (d) { return d.trim() })
                     .filter(function (d) { return /^[a-z]{2,3}(_[A-Z]{2})?$/.test(d) })
    }
    function dictLabel(d) {
        var l = Qt.locale(d)
        var name = l.nativeLanguageName || d
        return name.charAt(0).toUpperCase() + name.slice(1) + (d.indexOf("_") > 0 && (l.nativeTerritoryName || l.nativeCountryName) ? " (" + (l.nativeTerritoryName || l.nativeCountryName) + ")" : "") + "  ·  " + d
    }
    function set(key, value) { nullos.sonnetSet(key, value); rev++ }

    Component.onCompleted: refresh()

    Section {
        Row2 {
            label: "Check spelling as you type"
            sub: "Underlines words it doesn't know in KDE apps"
            QQC2.Switch { checked: pg.bool("checkerEnabledByDefault", true); onToggled: { pg.set("checkerEnabledByDefault", checked); pg.set("backgroundCheckerEnabled", checked) } }
        }
        Row2 {
            label: "Language"
            QQC2.ComboBox {
                Layout.preferredWidth: Kirigami.Units.gridUnit * 16
                enabled: pg.dicts.length > 0
                model: pg.dicts.length ? pg.dicts.map(pg.dictLabel) : ["No dictionaries installed"]
                currentIndex: { pg.rev; return pg.dicts.indexOf(String(nullos.sonnetGet("defaultLanguage", pg.dicts.indexOf("en_US") >= 0 ? "en_US" : pg.dicts[0] || ""))) }
                onActivated: function (i) { pg.set("defaultLanguage", pg.dicts[i]) }
            }
        }
        Row2 {
            label: "Detect the language automatically"
            QQC2.Switch { checked: pg.bool("autodetectLanguage", true); onToggled: pg.set("autodetectLanguage", checked) }
        }
        Row2 {
            label: "Skip words in ALL CAPITALS"
            QQC2.Switch { checked: pg.bool("skipUppercase", true); onToggled: pg.set("skipUppercase", checked) }
        }
        Row2 {
            label: "Skip run-together words"
            sub: "Like \"nullgrid\" or \"homelab\""
            QQC2.Switch { checked: pg.bool("skipRunTogether", true); onToggled: pg.set("skipRunTogether", checked) }
        }
    }
    QQC2.Label {
        Layout.fillWidth: true; wrapMode: Text.WordWrap; opacity: 0.6
        text: "Dictionaries come from aspell. More languages arrive as null packages (aspell-de, aspell-pl and so on)."
    }
}
