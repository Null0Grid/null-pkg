// Display: resolution, refresh rate, scale and brightness per screen (kscreen-doctor).
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

SettingsPage {
    id: pg
    title: "Display"
    property var outputs: []

    function refresh() {
        var j = {}
        try { j = JSON.parse(nullos.read("kscreen-doctor", ["-j"])) } catch (e) { pg.message = "Couldn't read the screens (kscreen-doctor)"; return }
        outputs = (j.outputs || []).filter(function (o) { return o.connected })
    }
    function run(arg) { nullos.start("display", "kscreen-doctor", [arg]) }
    // the screen's sizes, biggest first, and the refresh rates for one size
    function sizes(o) {
        var seen = {}, out = []
        o.modes.forEach(function (m) {
            var k = m.size.width + "x" + m.size.height
            if (!seen[k]) { seen[k] = true; out.push({ key: k, w: m.size.width, h: m.size.height }) }
        })
        return out.sort(function (a, b) { return b.w * b.h - a.w * a.h })
    }
    function rates(o, key) {
        return o.modes.filter(function (m) { return m.size.width + "x" + m.size.height === key })
                      .sort(function (a, b) { return b.refreshRate - a.refreshRate })
    }
    function currentMode(o) {
        for (var i = 0; i < o.modes.length; i++) if (String(o.modes[i].id) === String(o.currentModeId)) return o.modes[i]
        return o.modes[0]
    }
    readonly property var scales: [1, 1.25, 1.5, 1.75, 2]

    Component.onCompleted: refresh()
    Connections {
        target: nullos
        function onDone(tag, code, out) {
            if (tag !== "display") return
            if (code !== 0) pg.message = out || "The screen didn't take that setting"
            pg.refresh()
            nullos.start("desktop", "null-desktop", [])   // keep the desktop shortcuts in the corners
        }
    }

    Repeater {
        model: pg.outputs
        delegate: Section {
            id: sec
            required property var modelData
            readonly property var mode: pg.currentMode(modelData)
            readonly property string sizeKey: mode ? mode.size.width + "x" + mode.size.height : ""
            title: modelData.name + (pg.outputs.length > 1 && modelData.priority === 1 ? "  (main)" : "")

            Row2 {
                label: "Screen"
                QQC2.Switch {
                    visible: pg.outputs.length > 1
                    checked: modelData.enabled
                    onToggled: pg.run("output." + modelData.name + "." + (checked ? "enable" : "disable"))
                }
                QQC2.Label { visible: pg.outputs.length <= 1; text: "On"; opacity: 0.7 }
            }
            Row2 {
                label: "Resolution"
                visible: modelData.enabled
                QQC2.ComboBox {
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 10
                    model: pg.sizes(modelData).map(function (s) { return s.w + " × " + s.h })
                    currentIndex: pg.sizes(modelData).findIndex(function (s) { return s.key === sec.sizeKey })
                    onActivated: function (i) {
                        var best = pg.rates(modelData, pg.sizes(modelData)[i].key)[0]
                        pg.run("output." + modelData.name + ".mode." + best.id)
                    }
                }
            }
            Row2 {
                label: "Refresh rate"
                visible: modelData.enabled && pg.rates(modelData, sec.sizeKey).length > 1
                QQC2.ComboBox {
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 10
                    model: pg.rates(modelData, sec.sizeKey).map(function (m) { return Math.round(m.refreshRate) + " Hz" })
                    currentIndex: pg.rates(modelData, sec.sizeKey).findIndex(function (m) { return String(m.id) === String(modelData.currentModeId) })
                    onActivated: function (i) { pg.run("output." + modelData.name + ".mode." + pg.rates(modelData, sec.sizeKey)[i].id) }
                }
            }
            Row2 {
                label: "Scale"
                sub: "Makes text and windows bigger"
                visible: modelData.enabled
                QQC2.ComboBox {
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 10
                    model: pg.scales.map(function (s) { return Math.round(s * 100) + "%" })
                    currentIndex: {
                        var best = 0
                        pg.scales.forEach(function (s, i) { if (Math.abs(s - (modelData.scale || 1)) < Math.abs(pg.scales[best] - (modelData.scale || 1))) best = i })
                        return best
                    }
                    onActivated: function (i) { pg.run("output." + modelData.name + ".scale." + pg.scales[i]) }
                }
            }
            Row2 {
                label: "Brightness"
                visible: modelData.enabled && modelData.brightness !== undefined
                QQC2.Slider {
                    id: bri
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 10
                    from: 10; to: 100; stepSize: 5
                    value: modelData.brightness === undefined ? 100 : (modelData.brightness <= 1 ? modelData.brightness * 100 : modelData.brightness)
                    onPressedChanged: if (!pressed) pg.run("output." + modelData.name + ".brightness." + Math.round(value))
                }
                QQC2.Label { text: Math.round(bri.value) + "%"; Layout.preferredWidth: Kirigami.Units.gridUnit * 2 }
            }
        }
    }
    QQC2.Label { visible: pg.outputs.length === 0 && pg.message === ""; text: "No screens found"; opacity: 0.7 }
}
