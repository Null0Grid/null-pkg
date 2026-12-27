// Permissions: what each app has been allowed, from the desktop's permission store
// (the one Plasma's portals use when an app asks for the camera, location and so on).
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

SettingsPage {
    id: pg
    title: "Permissions"
    note: "What apps have asked for, and what you said. Switch one off to take it back; the reset button makes the app ask again."

    // table/id pairs the portals use, and how to show them
    readonly property var kinds: [
        { table: "devices",        id: "camera",       name: "Camera",            icon: "camera-web",        yesNo: true },
        { table: "devices",        id: "microphone",   name: "Microphone",        icon: "audio-input-microphone", yesNo: true },
        { table: "devices",        id: "speakers",     name: "Speakers",          icon: "audio-speakers",    yesNo: true },
        { table: "location",       id: "location",     name: "Location",          icon: "mark-location",     location: true },
        { table: "notifications",  id: "notification", name: "Notifications",     icon: "preferences-desktop-notification", yesNo: true },
        { table: "screenshot",     id: "screenshot",   name: "Take screenshots",  icon: "spectacle",         yesNo: true },
        { table: "background",     id: "background",   name: "Run in the background", icon: "chronometer",   yesNo: true },
        { table: "screencast",     id: "",             name: "Screen sharing",    icon: "video-display" },
        { table: "remote-desktop", id: "",             name: "Remote control",    icon: "krfb" }
    ]
    property var byApp: []                 // [{app, name, icon, items:[{kind, id, value}]}]
    property var nullApps: []              // null app bundles: [{name, base:[...], on:[...]}]
    // null-sandbox's interfaces, in the order they're shown
    readonly property var interfaces: [
        { id: "network",         name: "Internet and local network", icon: "network-wired" },
        { id: "wayland",         name: "Show windows",               icon: "window" },
        { id: "x11",             name: "Show windows (older X11)",   icon: "window-duplicate" },
        { id: "audio",           name: "Sound",                      icon: "audio-volume-high" },
        { id: "gpu",             name: "Graphics acceleration",      icon: "video-display" },
        { id: "camera",          name: "Camera",                     icon: "camera-web" },
        { id: "home",            name: "Your files (never ~/.ssh)",  icon: "user-home" },
        { id: "downloads",       name: "Downloads folder",           icon: "folder-download" },
        { id: "removable-media", name: "USB sticks and drives",      icon: "drive-removable-media" },
        { id: "desktop",         name: "Talk to the desktop",        icon: "preferences-desktop" }
    ]
    function overrideFile(app) { return nullos.home + "/.config/null-sandbox/" + app }
    function lines(text) { return text.split("\n").map(function (l) { return l.trim() }).filter(function (l) { return l && l[0] !== "#" }) }
    function refreshNull() {
        var list = []
        try { list = JSON.parse(nullos.read("null", ["list", "--json"]) || "[]") } catch (e) {}
        nullApps = list.filter(function (p) { return p.kind === "app" }).map(function (p) {
            var base = lines(nullos.readFile("/var/lib/null/apps/" + p.name + "/sandbox"))
            var on = base.slice()
            lines(nullos.readFile(overrideFile(p.name))).forEach(function (l) {
                var i = l.slice(1)
                if (l[0] === "+" && on.indexOf(i) < 0) on.push(i)
                if (l[0] === "-") on = on.filter(function (x) { return x !== i })
            })
            return { name: p.name, sandboxed: p.sandbox !== null, base: base, on: on }
        })
    }
    // keep only the differences from the recipe in ~/.config/null-sandbox/<app>
    function setInterface(app, iface, enabled) {
        var on = app.on.filter(function (x) { return x !== iface })
        if (enabled) on.push(iface)
        var out = []
        on.forEach(function (i) { if (app.base.indexOf(i) < 0) out.push("+" + i) })
        app.base.forEach(function (i) { if (on.indexOf(i) < 0) out.push("-" + i) })
        nullos.start("nullperm", "sh", ["-c", "mkdir -p \"$(dirname \"$1\")\" && printf '%s' \"$2\" > \"$1\"", "sh",
                                         overrideFile(app.name), out.map(function (l) { return l + "\n" }).join("")])
    }
    property var names: ({})

    function kindFor(table, id) {
        for (var i = 0; i < kinds.length; i++)
            if (kinds[i].table === table && (kinds[i].id === id || kinds[i].id === "")) return kinds[i]
        return { table: table, id: id, name: table + " / " + id, icon: "dialog-question" }
    }
    function allowed(kind, value) {
        if (kind.location) return value.length > 0 && value[0] !== "NONE"
        return value.length > 0 && value[0] === "yes"
    }
    function refresh() {
        if (Object.keys(names).length === 0) {
            var n = {}
            nullos.apps().forEach(function (a) { n[a.id.replace(/\.desktop$/, "")] = { name: a.name, icon: a.icon } })
            names = n
        }
        var tables = []
        kinds.forEach(function (k) { if (tables.indexOf(k.table) < 0) tables.push(k.table) })
        var groups = {}
        nullos.permissions(tables).forEach(function (p) {
            var g = groups[p.app]
            if (!g) {
                var info = pg.names[p.app] || {}
                g = groups[p.app] = { app: p.app, name: p.app === "" ? "Apps outside the sandbox" : (info.name || p.app),
                                      icon: p.app === "" ? "application-x-executable" : (info.icon || "application-x-executable"), items: [] }
            }
            g.items.push({ kind: pg.kindFor(p.table, p.id), table: p.table, id: p.id, value: p.value })
        })
        byApp = Object.keys(groups).map(function (k) { return groups[k] }).sort(function (a, b) { return a.name.localeCompare(b.name) })
    }

    Component.onCompleted: { refresh(); refreshNull() }
    Connections {
        target: nullos
        function onDone(tag, code, out) {
            if (tag === "nullperm") { if (code !== 0) pg.message = out; pg.refreshNull(); return }
            if (tag !== "perm") return
            if (code !== 0) pg.message = out
            pg.refresh()
        }
    }

    // ================= null app bundles: their sandbox
    Kirigami.Heading { text: "nullos apps"; level: 2; visible: pg.nullApps.length > 0 }
    QQC2.Label {
        visible: pg.nullApps.length > 0
        Layout.fillWidth: true; wrapMode: Text.WordWrap; opacity: 0.7
        text: "Apps installed with null run in a sandbox. They can only use what's switched on here; your SSH keys and passwords are never reachable. Changes apply the next time the app starts."
    }
    Repeater {
        model: pg.nullApps
        delegate: Section {
            id: nsec
            required property var modelData
            title: modelData.name
            QQC2.Label {
                visible: !nsec.modelData.sandboxed
                text: "Runs without a sandbox (its recipe says so)."
                color: Kirigami.Theme.neutralTextColor
            }
            Repeater {
                model: nsec.modelData.sandboxed ? pg.interfaces : []
                delegate: RowLayout {
                    required property var modelData
                    readonly property bool on: nsec.modelData.on.indexOf(modelData.id) >= 0
                    readonly property bool fromRecipe: nsec.modelData.base.indexOf(modelData.id) >= 0
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.largeSpacing
                    Kirigami.Icon { source: modelData.icon; Layout.preferredWidth: Kirigami.Units.iconSizes.small; Layout.preferredHeight: Layout.preferredWidth }
                    QQC2.Label { text: modelData.name; Layout.fillWidth: true }
                    QQC2.Label {
                        visible: on !== fromRecipe
                        text: on ? "added by you" : "taken away by you"
                        opacity: 0.6; font: Kirigami.Theme.smallFont
                    }
                    QQC2.Switch {
                        checked: on
                        onToggled: pg.setInterface(nsec.modelData, modelData.id, checked)
                        Accessible.name: modelData.name + " for " + nsec.modelData.name
                    }
                }
            }
        }
    }
    Kirigami.Heading { text: "Desktop permissions"; level: 2; visible: pg.nullApps.length > 0; Layout.topMargin: Kirigami.Units.largeSpacing }

    Repeater {
        model: pg.byApp
        delegate: Section {
            id: appSec
            required property var modelData
            RowLayout {
                spacing: Kirigami.Units.largeSpacing
                Kirigami.Icon { source: appSec.modelData.icon; Layout.preferredWidth: Kirigami.Units.iconSizes.medium; Layout.preferredHeight: Layout.preferredWidth }
                ColumnLayout {
                    spacing: 0
                    Kirigami.Heading { text: appSec.modelData.name; level: 3 }
                    QQC2.Label { text: appSec.modelData.app; visible: appSec.modelData.app !== ""; opacity: 0.6; font: Kirigami.Theme.smallFont }
                }
            }
            Repeater {
                model: appSec.modelData.items
                delegate: RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.largeSpacing
                    Kirigami.Icon { source: modelData.kind.icon; Layout.preferredWidth: Kirigami.Units.iconSizes.small; Layout.preferredHeight: Layout.preferredWidth; Layout.leftMargin: Kirigami.Units.iconSizes.medium + Kirigami.Units.largeSpacing }
                    QQC2.Label { text: modelData.kind.name; Layout.fillWidth: true }
                    QQC2.Label {
                        visible: !modelData.kind.yesNo && !modelData.kind.location
                        text: "Remembered"; opacity: 0.6
                    }
                    QQC2.Switch {
                        visible: !!modelData.kind.yesNo || !!modelData.kind.location
                        checked: pg.allowed(modelData.kind, modelData.value)
                        onToggled: {
                            var v = modelData.kind.location ? (checked ? ["EXACT", "0"] : ["NONE", "0"]) : [checked ? "yes" : "no"]
                            nullos.setPermission(modelData.table, modelData.id, appSec.modelData.app, v)
                        }
                        Accessible.name: modelData.kind.name + " for " + appSec.modelData.name
                    }
                    QQC2.ToolButton {
                        icon.name: "edit-reset"
                        onClicked: nullos.resetPermission(modelData.table, modelData.id, appSec.modelData.app)
                        QQC2.ToolTip.text: "Forget: ask again next time"; QQC2.ToolTip.visible: hovered
                        Accessible.name: "Forget " + modelData.kind.name + " for " + appSec.modelData.name
                    }
                }
            }
        }
    }

    Section {
        visible: pg.byApp.length === 0
        Row2 { label: "No app has asked for anything yet"; sub: "When one asks for the camera, location or a screenshot, it shows up here." }
    }
    QQC2.Label {
        Layout.fillWidth: true; wrapMode: Text.WordWrap; opacity: 0.6
        visible: pg.nullApps.length === 0
        text: "Apps you install with null will show here with their sandbox switches."
    }
}
