// The top of the Keyboard and Mouse & Touchpad pages: the main device, adding one, and the
// selected device (green) whose options follow. null-input-guard does the work: allowing,
// switching on and off, blocking new ones (pkexec, so your password) and your own choices of
// main device and layouts (no password). Rows put inside this item are the selected device's
// own options and show under On/Off.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

ColumnLayout {
    id: picker
    property string kind: "keyboard"              // keyboard or pointer
    property var page
    property var info: ({ block: false, builtin: {}, open: false, devices: [] })
    property var prefs: ({ main: {}, layouts: {} })
    property string selectedId: ""
    property bool busy: false
    default property alias options: extra.data
    readonly property string tool: "/usr/libexec/null-input-guard"
    readonly property string noun: kind === "keyboard" ? "keyboard" : "mouse"
    // added devices: the built-in ones and the ones you allowed; main first
    readonly property var added: {
        var main = prefs.main[kind] || ""
        var l = info.devices.filter(function (d) { return d.kind === picker.kind && (d.builtin || d.allowed) })
        l.sort(function (a, b) { return (b.id === main) - (a.id === main) })
        return l
    }
    readonly property var waiting: info.devices.filter(function (d) { return d.kind === picker.kind && !d.builtin && !d.allowed })
    readonly property var selected: {
        for (var i = 0; i < added.length; i++) if (added[i].id === selectedId) return added[i]
        return added.length ? added[0] : null
    }
    readonly property string mainId: prefs.main[kind] || (added.length ? added[0].id : "")
    Layout.fillWidth: true
    spacing: Kirigami.Units.largeSpacing

    function refresh() {
        try { info = JSON.parse(nullos.read(tool, ["list"])) } catch (e) { info = { block: false, builtin: {}, open: false, devices: [], missing: true } }
        try { prefs = JSON.parse(nullos.read(tool, ["prefs"])) } catch (e) { prefs = { main: {}, layouts: {} } }
    }
    function run(args) { busy = true; nullos.start("pick-" + kind, "pkexec", [tool].concat(args)) }
    function mine(args) { nullos.read(tool, args); refresh() }          // your own choices, no password
    function idText(d) {
        if (!d) return ""
        if (d.builtin) return d.detail
        var p = d.id.split(":")
        if (p[0] === "bt") return "MAC " + d.id.slice(3).toUpperCase()
        if (p[0] === "usb") return "USB " + p[1] + ":" + p[2] + (p.length > 3 && p.slice(3).join(":") !== d.name ? " · " + p.slice(3).join(":") : "")
        return d.id
    }
    function title(d) { return d.name + (d.id === mainId ? "  (main)" : "") }
    // your only working keyboard, or mouse or touchpad: it can't be switched off or removed
    readonly property bool lastOne: !!selected && !selected.builtin && !!selected.last
    readonly property string lastText: "Your only working " + (kind === "keyboard" ? "keyboard" : "mouse or touchpad") + ". Add another one to switch this off"
    function stateText(d) {
        switch (d.why) {
        case "fallback": return "Off while another " + noun + " works"
        case "off": return "Switched off"
        case "away": return "Not plugged in"
        case "new": return "Blocked until you add it"
        }
        return "Working"
    }
    Component.onCompleted: refresh()
    Connections {
        target: nullos
        function onDone(tag, code, out) {
            if (tag !== "pick-" + picker.kind) return
            picker.busy = false
            if (code !== 0 && code !== 126) picker.page.message = out.replace(/^null-input-guard: /, "") || "That didn't work"
            picker.refresh()
        }
    }
    Timer { interval: 3000; repeat: true; running: !picker.busy && !addDialog.opened; onTriggered: picker.refresh() }

    Kirigami.InlineMessage {
        Layout.fillWidth: true
        visible: picker.info.open
        type: Kirigami.MessageType.Warning
        text: "Started with nullos.input=open: every keyboard and mouse works until you restart."
    }
    QQC2.Label {
        visible: !!picker.info.missing
        text: "The keyboard and mouse lock isn't installed. Run install.sh again."
        opacity: 0.7
    }

    Section {
        visible: !picker.info.missing
        Row2 {
            label: "Main " + picker.noun
            QQC2.ComboBox {
                Layout.preferredWidth: Kirigami.Units.gridUnit * 16
                model: picker.added.map(function (d) { return d.name })
                currentIndex: Math.max(0, picker.added.findIndex(function (d) { return d.id === picker.mainId }))
                onActivated: function (i) { picker.mine(["main", picker.kind, picker.added[i].id]) }
            }
        }
        QQC2.Button {
            Layout.fillWidth: true
            text: "Add " + picker.noun
            icon.name: "list-add"
            enabled: !picker.busy
            onClicked: addDialog.open()
        }
        Row2 {
            label: "Block new keyboards and mice"
            sub: picker.info.block ? "Anything plugged in or connected stays off until you add it here"
                                   : "Off: anything you plug in works right away"
            QQC2.Switch { checked: picker.info.block; enabled: !picker.busy; onToggled: picker.run(["block", checked ? "on" : "off"]) }
        }
    }

    Section {
        visible: !picker.info.missing && picker.selected !== null
        RowLayout {
            Layout.fillWidth: true
            spacing: Kirigami.Units.largeSpacing
            QQC2.ComboBox {
                id: choose
                Layout.preferredWidth: Kirigami.Units.gridUnit * 14
                model: picker.added.map(picker.title)
                currentIndex: picker.selected ? picker.added.indexOf(picker.selected) : -1
                onActivated: function (i) { picker.selectedId = picker.added[i].id }
                background: Rectangle {      // green: the one the options below change
                    radius: 6
                    color: Qt.rgba(0.22, 0.83, 0.33, 0.10)
                    border.color: "#39d353"
                    border.width: 2
                }
                contentItem: QQC2.Label {
                    leftPadding: Kirigami.Units.largeSpacing
                    text: choose.displayText
                    color: "#39d353"
                    font.bold: true
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                }
            }
            QQC2.Label { text: "OPTIONS"; font.bold: true; opacity: 0.8 }
            Item { Layout.fillWidth: true }
            QQC2.Label {
                text: picker.idText(picker.selected)
                opacity: 0.75
                elide: Text.ElideMiddle
                Layout.maximumWidth: Kirigami.Units.gridUnit * 16
            }
        }
        Row2 {
            label: "On/Off"
            sub: !picker.selected ? "" : picker.selected.builtin
                 ? (picker.info.builtin[picker.kind] === "fallback" ? "Off while another " + picker.noun + " works; on when none does" : "Always on")
                 : picker.lastOne ? picker.lastText : picker.stateText(picker.selected)
            QQC2.Switch {
                enabled: !picker.busy && !!picker.selected && picker.selected.why !== "away" && !picker.lastOne
                checked: !!picker.selected && (picker.selected.builtin ? picker.info.builtin[picker.kind] !== "fallback" : picker.selected.why !== "off")
                onToggled: {
                    if (picker.selected.builtin) picker.run(["builtin", picker.kind, checked ? "always" : "fallback"])
                    else picker.run([checked ? "on" : "off", picker.selected.id])
                }
            }
        }
        ColumnLayout { id: extra; Layout.fillWidth: true; spacing: Kirigami.Units.largeSpacing }
        Row2 {
            visible: !!picker.selected && !picker.selected.builtin
            label: "Remove this " + picker.noun
            sub: picker.lastOne ? picker.lastText
                 : picker.info.block ? "It stops working until you add it again" : "It's forgotten, but still works while Block new is off"
            QQC2.Button { text: "Remove"; icon.name: "list-remove"; enabled: !picker.busy && !picker.lastOne; onClicked: picker.run(["forget", picker.selected.id]) }
        }
    }

    QQC2.Dialog {
        id: addDialog
        parent: QQC2.Overlay.overlay
        x: parent ? Math.round((parent.width - width) / 2) : 0
        y: parent ? Math.round((parent.height - height) / 3) : 0
        width: Math.min(parent ? parent.width - 40 : 500, Kirigami.Units.gridUnit * 28)
        modal: true
        title: "Add a " + picker.noun
        contentHeight: addCol.implicitHeight      // the window's X closes it
        ColumnLayout {
            id: addCol
            width: addDialog.availableWidth
            spacing: Kirigami.Units.largeSpacing
            QQC2.Label {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: picker.waiting.length ? "Plugged in or connected, not added yet. Adding one asks for your password."
                                            : "Plug in or connect the " + picker.noun + " (pair it in Bluetooth & Signals first), and it shows up here."
            }
            Repeater {
                model: picker.waiting
                delegate: Row2 {
                    required property var modelData
                    label: modelData.name
                    sub: picker.idText(modelData) + (modelData.why === "new" ? " · blocked" : " · working, not added")
                    QQC2.Button {
                        text: "Add"
                        enabled: !picker.busy
                        onClicked: { picker.selectedId = modelData.id; picker.run(["allow", modelData.id]); addDialog.close() }
                    }
                }
            }
        }
    }
}
