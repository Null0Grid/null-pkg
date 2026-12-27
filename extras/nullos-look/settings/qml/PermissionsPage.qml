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

    Component.onCompleted: refresh()
    Connections {
        target: nullos
        function onDone(tag, code, out) {
            if (tag !== "perm") return
            if (code !== 0) pg.message = out
            pg.refresh()
        }
    }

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
        text: "File and network access per app comes with the nullos sandbox (checklist step 46), and will show here too."
    }
}
