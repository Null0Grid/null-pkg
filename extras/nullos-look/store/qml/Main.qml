// Null Store: the window. It holds the catalog (from null-store-backend), the jobs that are
// running, and every action; the pages only show things and call these functions.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Dialogs
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

QQC2.ApplicationWindow {
    id: root
    visible: true
    width: 1180; height: 780
    minimumWidth: 760; minimumHeight: 520
    title: "Null Store"
    color: Kirigami.Theme.backgroundColor

    property var apps: []
    property var byKey: ({})
    property var featuredKeys: []
    property var categories: []
    property bool loaded: false
    property bool hasListing: true
    property bool hasCommunity: true
    property int checked: 0
    readonly property bool hasFlatpak: store.exists("/usr/bin/flatpak")
    property var jobs: ({})              // key -> "install" | "update" | "remove" | "revert"
    property string message: ""
    property bool checking: false

    property string page: ["home", "search", "installed"].indexOf(startPage) >= 0 ? startPage : startPage === "updates" ? "installed" : "home"
    property string appKey: startApp
    property string query: ""
    property string category: ""

    readonly property var featured: featuredKeys.map(function (k) { return byKey[k] }).filter(function (a) { return !!a })
    readonly property var installed: apps.filter(function (a) { return a.installed })
    readonly property var ours: apps.filter(function (a) { return a.maker === "Null Labs" })
    readonly property var updates: apps.filter(function (a) { return a.installed && a.update })

    // ---- catalog
    function load() { store.start("catalog", store.helper, ["catalog"]) }
    Connections {
        target: store
        function onDone(tag, code, output) {
            if (tag === "catalog") {
                try {
                    var c = JSON.parse(output)
                    var m = {}
                    c.apps.forEach(function (a) { m[a.key] = a })
                    root.byKey = m; root.apps = c.apps; root.featuredKeys = c.featured
                    root.categories = c.categories; root.hasListing = c.flathub; root.hasCommunity = c.community; root.checked = c.checked
                    root.loaded = true
                    // check for updates on their own, at most every 6 hours
                    if (root.hasFlatpak && !root.checking && Date.now() / 1000 - c.checked > 6 * 3600) root.checkUpdates()
                } catch (e) { root.message = "Couldn't read the app list: " + (output.split("\n").pop() || e) }
                return
            }
            if (tag === "updates" || tag === "refresh") {
                root.checking = false
                if (code !== 0) root.message = tag === "refresh" ? "Couldn't download the Flathub listing. Check the network and try again" : "Couldn't check for updates"
                load(); return
            }
            if (tag.indexOf("job:") === 0) {
                var key = tag.slice(4)
                var j = Object.assign({}, root.jobs); delete j[key]; root.jobs = j
                if (code !== 0) {
                    var lines = output.split("\n").filter(function (l) { return l.trim() !== "" })
                    root.message = (byKey[key] ? byKey[key].name + ": " : "") + (lines.length ? lines[lines.length - 1] : "it didn't work")
                }
                load(); return
            }
            if (tag === "file") {
                if (code !== 0) root.message = "Couldn't install that file: " + output.split("\n").pop()
                load()
            }
        }
    }
    function checkUpdates() { checking = true; store.start("updates", store.helper, ["updates"]) }
    function refreshListing() { checking = true; store.start("refresh", store.helper, ["refresh"]) }

    // ---- actions
    function job(app, kind, cmd, args) {
        var j = Object.assign({}, jobs); j[app.key] = kind; jobs = j
        message = ""
        store.start("job:" + app.key, cmd, args)
    }
    readonly property var fp: ["--user", "-y", "--noninteractive"]
    function install(app) {
        if (app.github) job(app, "install", store.helper, ["ours-install", app.id])
        else if (app.source === "community") job(app, "install", store.helper, ["community-install", app.id])
        else if (app.source === "flathub") job(app, "install", "flatpak", ["install"].concat(fp, ["flathub", app.id]))
        else job(app, "install", "null", ["--no-color", "install", app.id])        // yours, no password
    }
    function update(app) {
        if (app.github) job(app, "update", store.helper, ["ours-install", app.id])
        else if (app.source === "community") job(app, "update", store.helper, ["community-install", app.id])
        else if (app.source === "flathub") job(app, "update", "flatpak", ["update"].concat(fp, [app.id]))
        else if (app.user) job(app, "update", "null", ["--no-color", "install", app.id])   // the newer recipe
        else job(app, "update", "pkexec", ["/usr/bin/null", "--no-color", "upgrade", app.id])
    }
    function updateAll() { updates.forEach(function (a) { if (!jobs[a.key]) update(a) }) }
    function remove(app) {
        if (app.github) job(app, "remove", store.helper, ["ours-remove", app.id])
        else if (app.source === "community") job(app, "remove", store.helper, ["community-remove", app.id])
        else if (app.source === "flathub") job(app, "remove", "flatpak", ["uninstall"].concat(fp, [app.id]))
        else if (app.user) job(app, "remove", "null", ["--no-color", "remove", app.id])
        else job(app, "remove", "pkexec", ["/usr/bin/null", "--no-color", "remove", app.id])
    }
    function revert(app) {
        if (app.user) job(app, "revert", "null", ["--no-color", "revert", app.id])
        else job(app, "revert", "pkexec", ["/usr/bin/null", "--no-color", "revert", app.id])
    }
    function open(app) { if (!store.launch(app.source, app.id)) message = "Couldn't open " + app.name }
    function askRemove(app) { removeDialog.app = app; removeDialog.open() }
    function installFile(path) {
        if (/\.flatpakref$|\.flatpak$/i.test(path)) store.start("file", "flatpak", ["install"].concat(fp, [path]))
        else if (/\.appimage$/i.test(path)) message = "AppImages come with null get (checklist step 48d). For now, make the file executable and run it"
        else message = "The Store installs .flatpakref and .flatpak files"
    }

    // ---- navigation
    function go(p) { appKey = ""; page = p }
    function showApp(key) { appKey = key }
    function search(text) { query = text; category = ""; appKey = ""; page = "search" }
    function showCategory(key) { category = key; query = ""; appKey = ""; page = "search" }

    Component.onCompleted: { load(); if (startFile) installFile(startFile) }

    FileDialog {
        id: fileDialog
        title: "Install from file"
        nameFilters: ["Apps (*.flatpakref *.flatpak *.AppImage *.appimage)", "All files (*)"]
        onAccepted: root.installFile(selectedFile.toString().replace(/^file:\/\//, ""))
    }
    QQC2.Dialog {
        id: removeDialog
        property var app: ({})
        parent: QQC2.Overlay.overlay
        x: Math.round((parent.width - width) / 2); y: Math.round((parent.height - height) / 3)
        modal: true
        title: "Remove " + (removeDialog.app.name || "") + "?"
        contentHeight: removeText.implicitHeight
        QQC2.Label {
            id: removeText; width: 380; wrapMode: Text.Wrap
            text: removeDialog.app.source === "flathub" ? "Its files go. Your own data in ~/.var/app/" + removeDialog.app.id + " stays, so it's there if you install it again."
                : removeDialog.app.source === "community" ? "Its files go. Your own data in ~/.var/null/ai-" + removeDialog.app.id + " stays, so it's there if you install it again."
                : removeDialog.app.github ? "Its files go. Your own data in ~/.var/null/" + removeDialog.app.id + " stays, so it's there if you install it again."
                : "Its files go from ~/Applications. Your own documents stay."
        }
        footer: QQC2.DialogButtonBox {
            QQC2.Button { text: "Cancel"; QQC2.DialogButtonBox.buttonRole: QQC2.DialogButtonBox.RejectRole }
            QQC2.Button { text: "Remove"; QQC2.DialogButtonBox.buttonRole: QQC2.DialogButtonBox.AcceptRole }
        }
        onAccepted: root.remove(removeDialog.app)
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0
        Sidebar { Layout.fillHeight: true; Layout.preferredWidth: 240 }
        ColumnLayout {
            Layout.fillWidth: true; Layout.fillHeight: true
            spacing: 0
            Kirigami.InlineMessage {
                Layout.fillWidth: true; Layout.margins: 12
                visible: root.message !== ""
                type: Kirigami.MessageType.Warning
                text: root.message
                showCloseButton: true
                onVisibleChanged: if (!visible) root.message = ""
            }
            Kirigami.InlineMessage {
                Layout.fillWidth: true; Layout.margins: 12
                visible: root.loaded && !root.hasFlatpak
                type: Kirigami.MessageType.Information
                text: "Flathub apps need Flatpak: sudo null install flatpak. nullos apps work without it"
            }
            Kirigami.InlineMessage {
                Layout.fillWidth: true; Layout.margins: 12
                visible: root.loaded && ((root.hasFlatpak && !root.hasListing) || !root.hasCommunity)
                type: Kirigami.MessageType.Information
                text: root.hasFlatpak && !root.hasListing && !root.hasCommunity ? "The app listings (Flathub and community AppImages) aren't downloaded yet"
                    : !root.hasCommunity ? "The community AppImage listing isn't downloaded yet" : "The Flathub listing isn't downloaded yet"
                actions: [Kirigami.Action { text: root.checking ? "Downloading…" : "Download it"; enabled: !root.checking; onTriggered: root.refreshListing() }]
            }
            Loader {
                Layout.fillWidth: true; Layout.fillHeight: true
                source: root.appKey !== "" ? "AppPage.qml"
                      : root.page === "search" ? "SearchPage.qml" : root.page === "installed" ? "InstalledPage.qml" : "HomePage.qml"
            }
        }
    }
}
