// Default Apps: which app opens each kind of thing. Written to ~/.config/mimeapps.list
// (the freedesktop standard every desktop and toolkit reads), plus kdeglobals for the
// browser and the terminal, which Plasma also looks up there.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

SettingsPage {
    id: pg
    title: "Default Apps"
    note: "The app that opens each kind of link or file."
    property var all: []
    property var current: ({})            // kind id -> desktop id
    property int pendingWrites: 0

    readonly property var kinds: [
        { id: "browser",  name: "Web browser",  icon: "internet-web-browser",
          mimes: ["x-scheme-handler/http", "x-scheme-handler/https", "text/html", "application/xhtml+xml"] },
        { id: "mail",     name: "Email",        icon: "internet-mail",       mimes: ["x-scheme-handler/mailto"] },
        { id: "files",    name: "File manager", icon: "system-file-manager", mimes: ["inode/directory"], category: "FileManager" },
        { id: "terminal", name: "Terminal",     icon: "utilities-terminal",  mimes: [], category: "TerminalEmulator" },
        { id: "text",     name: "Text editor",  icon: "accessories-text-editor", mimes: ["text/plain"] },
        { id: "image",    name: "Pictures",     icon: "image-x-generic",
          mimes: ["image/png", "image/jpeg", "image/gif", "image/webp", "image/svg+xml", "image/bmp"] },
        { id: "video",    name: "Video",        icon: "video-x-generic",
          mimes: ["video/mp4", "video/x-matroska", "video/webm", "video/quicktime", "video/x-msvideo"] },
        { id: "audio",    name: "Music",        icon: "audio-x-generic",
          mimes: ["audio/mpeg", "audio/flac", "audio/ogg", "audio/x-wav", "audio/mp4", "audio/aac"] },
        { id: "pdf",      name: "PDF documents", icon: "application-pdf",    mimes: ["application/pdf"] }
    ]

    // apps that can open this kind: they list its first type, or sit in its category
    function candidates(kind) {
        return all.filter(function (a) {
            if (kind.category && (a.categories || []).indexOf(kind.category) >= 0) return true
            return kind.mimes.length > 0 && (a.mimes || []).indexOf(kind.mimes[0]) >= 0
        }).sort(function (a, b) { return a.name.localeCompare(b.name) })
    }
    function readKey(file, group, key) {
        return nullos.read("kreadconfig6", ["--file", file, "--group", group, "--key", key]).trim()
    }
    function refresh() {
        all = nullos.apps()
        var c = {}
        kinds.forEach(function (k) {
            if (k.id === "terminal") c[k.id] = readKey("kdeglobals", "General", "TerminalService")
            else c[k.id] = readKey("mimeapps.list", "Default Applications", k.mimes[0]).split(";")[0]
        })
        current = c
    }
    function write(args) { pendingWrites++; nullos.start("defapps", "kwriteconfig6", args) }
    function choose(kind, app) {
        if (kind.id === "terminal") {
            write(["--file", "kdeglobals", "--group", "General", "--key", "TerminalService", app.id])
            write(["--file", "kdeglobals", "--group", "General", "--key", "TerminalApplication", (app.exec || "").split(" ")[0]])
        } else {
            kind.mimes.forEach(function (m) {
                write(["--file", "mimeapps.list", "--group", "Default Applications", "--key", m, app.id])
            })
            if (kind.id === "browser")
                write(["--file", "kdeglobals", "--group", "General", "--key", "BrowserApplication", app.id])
        }
    }

    Component.onCompleted: refresh()
    Connections {
        target: nullos
        function onDone(tag, code, out) {
            if (tag !== "defapps") return
            if (code !== 0) pg.message = out || "Couldn't save that choice"
            if (--pg.pendingWrites <= 0) { pg.pendingWrites = 0; pg.refresh() }
        }
    }

    Section {
        Repeater {
            model: pg.kinds
            delegate: RowLayout {
                id: kr
                required property var modelData
                required property int index
                readonly property var options: pg.candidates(modelData)
                readonly property int chosen: options.findIndex(function (a) { return a.id === pg.current[modelData.id] })
                Layout.fillWidth: true
                spacing: Kirigami.Units.largeSpacing
                Kirigami.Icon { source: modelData.icon; Layout.preferredWidth: Kirigami.Units.iconSizes.medium; Layout.preferredHeight: Layout.preferredWidth }
                QQC2.Label { text: modelData.name; Layout.fillWidth: true }
                QQC2.ComboBox {
                    id: combo
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 16
                    enabled: kr.options.length > 0
                    model: kr.options
                    textRole: "name"
                    currentIndex: kr.chosen
                    displayText: kr.options.length === 0 ? "No app installed for this"
                               : kr.chosen < 0 ? "Choose an app" : currentText
                    onActivated: function (i) { pg.choose(kr.modelData, kr.options[i]) }
                    delegate: QQC2.ItemDelegate {
                        required property var modelData
                        required property int index
                        width: combo.width
                        text: modelData.name
                        icon.name: modelData.icon || "application-x-executable"
                        highlighted: combo.highlightedIndex === index
                    }
                }
            }
        }
    }
    QQC2.Label {
        Layout.fillWidth: true; wrapMode: Text.WordWrap; opacity: 0.6
        text: "Apps show up here once they're installed. Null Grid appears under Web browser when it's on this machine."
    }
}
