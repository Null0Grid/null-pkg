// Sound: output and input device, volume and mute (pactl, which talks to PipeWire).
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

SettingsPage {
    id: pg
    title: "Sound"
    property var sinks: []
    property var sources: []
    property string defSink: ""
    property string defSource: ""

    function list(kind) {
        try { return JSON.parse(nullos.read("pactl", ["-f", "json", "list", kind])) } catch (e) { return [] }
    }
    function refresh() {
        sinks = list("sinks")
        sources = list("sources").filter(function (s) { return !/\.monitor$/.test(s.name) })   // monitors aren't microphones
        defSink = nullos.read("pactl", ["get-default-sink"]).trim()
        defSource = nullos.read("pactl", ["get-default-source"]).trim()
        if (sinks.length === 0 && sources.length === 0)
            pg.message = "No sound devices found. Is PipeWire running? (systemctl --user status pipewire-pulse)"
    }
    function volumeOf(d) {   // the first channel's level, as a number
        for (var ch in d.volume) return parseInt(d.volume[ch].value_percent) || 0
        return 0
    }
    function indexOf(list, name) { for (var i = 0; i < list.length; i++) if (list[i].name === name) return i; return -1 }
    function pa(args) { nullos.start("sound", "pactl", args) }

    Component.onCompleted: refresh()
    Connections {
        target: nullos
        function onDone(tag, code, out) {
            if (tag !== "sound") return
            if (code !== 0) pg.message = out
            pg.refresh()
        }
    }

    component DeviceCard: Section {
        id: card
        property var devices: []
        property string current: ""
        property string kind              // "sink" or "source"
        readonly property var dev: devices[pg.indexOf(devices, current)]
        visible: devices.length > 0
        Row2 {
            label: "Device"
            QQC2.ComboBox {
                Layout.preferredWidth: Kirigami.Units.gridUnit * 16
                model: card.devices.map(function (d) { return d.description })
                currentIndex: pg.indexOf(card.devices, card.current)
                onActivated: function (i) { pg.pa(["set-default-" + card.kind, card.devices[i].name]) }
            }
        }
        Row2 {
            label: "Volume"
            visible: card.dev !== undefined
            QQC2.ToolButton {
                icon.name: card.dev && card.dev.mute ? (card.kind === "sink" ? "audio-volume-muted" : "microphone-sensitivity-muted")
                                                     : (card.kind === "sink" ? "audio-volume-high" : "microphone-sensitivity-high")
                onClicked: pg.pa(["set-" + card.kind + "-mute", card.current, "toggle"])
                QQC2.ToolTip.text: card.dev && card.dev.mute ? "Unmute" : "Mute"; QQC2.ToolTip.visible: hovered
                Accessible.name: card.dev && card.dev.mute ? "Unmute" : "Mute"
            }
            QQC2.Slider {
                id: vol
                Layout.preferredWidth: Kirigami.Units.gridUnit * 12
                from: 0; to: 100; stepSize: 1
                value: card.dev ? pg.volumeOf(card.dev) : 0
                enabled: !!card.dev && !card.dev.mute
                // set it when the drag ends (or on each arrow-key step), not on every pixel
                function apply() { pg.pa(["set-" + card.kind + "-volume", card.current, Math.round(value) + "%"]) }
                onPressedChanged: if (!pressed) apply()
                onMoved: if (!pressed) apply()
            }
            QQC2.Label { text: Math.round(vol.value) + "%"; Layout.preferredWidth: Kirigami.Units.gridUnit * 2 }
        }
    }

    DeviceCard { title: "Output"; kind: "sink"; devices: pg.sinks; current: pg.defSink }
    DeviceCard { title: "Input"; kind: "source"; devices: pg.sources; current: pg.defSource }
}
