// Which keyboards (or mice and touchpads) work: the Keyboard and Mouse & Touchpad pages' list.
// null-input-guard decides and blocks devices in the kernel; changes go through pkexec, so
// allowing a device always needs your password.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

ColumnLayout {
    id: guard
    property string kind: "keyboard"          // keyboard or pointer
    property var page                         // the SettingsPage, for its message line
    property var info: ({ block: false, builtin: {}, open: false, devices: [] })
    property bool busy: false
    readonly property string tool: "/usr/libexec/null-input-guard"
    readonly property var devices: info.devices.filter(function (d) { return d.kind === guard.kind })
    readonly property string things: kind === "keyboard" ? "keyboards" : "mice and touchpads"
    Layout.fillWidth: true
    spacing: Kirigami.Units.largeSpacing

    function refresh() {
        var out = nullos.read(tool, ["list"])
        try { info = JSON.parse(out) } catch (e) { info = { block: false, builtin: {}, open: false, devices: [], missing: true } }
    }
    function run(args) { busy = true; nullos.start("guard-" + kind, "pkexec", [tool].concat(args)) }
    function busName(d) { return d.builtin ? d.detail : d.bus === "usb" ? "USB" : d.bus === "bluetooth" ? "Bluetooth" : d.bus }
    function stateText(d) {
        switch (d.why) {
        case "builtin": case "allowed": case "unknown": case "open": return "Working"
        case "fallback": return "Off while another one works"
        case "off": return "Switched off"
        case "away": return "Not plugged in"
        case "new": return "Blocked: new device"
        }
        return ""
    }
    Component.onCompleted: refresh()
    Connections {
        target: nullos
        function onDone(tag, code, out) {
            if (tag !== "guard-" + guard.kind) return
            guard.busy = false
            if (code !== 0 && code !== 126) guard.page.message = out.replace(/^null-input-guard: /, "") || "That didn't work"
            guard.refresh()
        }
    }
    Timer { interval: 3000; repeat: true; running: !guard.busy; onTriggered: guard.refresh() }   // devices come and go

    Section {
        title: "Which " + guard.things + " work"
        Kirigami.InlineMessage {
            Layout.fillWidth: true
            visible: guard.info.open
            type: Kirigami.MessageType.Warning
            text: "Started with nullos.input=open: every keyboard and mouse works until you restart."
        }
        QQC2.Label {
            visible: !!guard.info.missing
            text: "The keyboard and mouse lock isn't installed. Run install.sh again."
            opacity: 0.7
        }
        Row2 {
            visible: !guard.info.missing
            label: "Block new keyboards and mice"
            sub: guard.info.block ? "Anything plugged in or connected later stays off until you allow it here"
                                   : "On: what is plugged in now stays allowed, anything new waits for you"
            QQC2.Switch { checked: guard.info.block; enabled: !guard.busy; onToggled: guard.run(["block", checked ? "on" : "off"]) }
        }
        Repeater {
            model: guard.devices
            delegate: Row2 {
                id: dev
                required property var modelData
                readonly property var d: modelData
                label: d.name
                sub: guard.busName(d) + " · " + guard.stateText(d)
                // the laptop's own: always, or only when nothing else works
                QQC2.ComboBox {
                    visible: dev.d.builtin
                    enabled: !guard.busy
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 12
                    model: ["Always on", "Off while another works"]
                    currentIndex: guard.info.builtin[guard.kind] === "fallback" ? 1 : 0
                    onActivated: function (i) { guard.run(["builtin", guard.kind, i ? "fallback" : "always"]) }
                }
                QQC2.Button {
                    visible: !dev.d.builtin && !dev.d.allowed
                    enabled: !guard.busy
                    text: "Allow"
                    icon.name: "dialog-ok"
                    onClicked: guard.run(["allow", dev.d.id])
                }
                QQC2.Switch {
                    visible: !dev.d.builtin && dev.d.allowed && dev.d.why !== "away"
                    enabled: !guard.busy
                    checked: dev.d.why !== "off"
                    onToggled: guard.run([checked ? "on" : "off", dev.d.id])
                }
                QQC2.Button {
                    visible: !dev.d.builtin && dev.d.allowed
                    enabled: !guard.busy
                    text: "Forget"
                    onClicked: guard.run(["forget", dev.d.id])
                }
            }
        }
        QQC2.Label {
            visible: guard.devices.filter(function (d) { return !d.builtin }).length > 1
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            opacity: 0.65
            font: Kirigami.Theme.smallFont
            text: "Switch on only the ones you use. Two can work at the same time if you switch both on."
        }
    }
}
