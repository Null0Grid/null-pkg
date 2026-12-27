// Apps & Updates: the null package manager. Reading needs no password; checking, installing,
// updating and removing go through pkexec. Builds run as the null-build service, like the
// commands in the build notes, so they keep going if this window closes.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

SettingsPage {
    id: pg
    title: "Apps & Updates"
    readonly property string log: "/var/log/null-build.log"
    property var installed: []
    property var available: []
    property bool building: false
    property string buildLine: ""
    property string checking: ""          // "" or what's running: check / remove
    property bool showAll: false

    readonly property var upgradable: installed.filter(function (p) { return p.upgradable })
    readonly property var upstream: installed.filter(function (p) { return p.upstream_newer && !p.core })
    readonly property var apps: installed.filter(function (p) { return p.kind === "app" })
    readonly property var getApps: available.filter(function (p) { return p.kind === "app" && p.ready })
    readonly property string lastCheck: {
        var t = ""; installed.forEach(function (p) { if (p.checked_at && p.checked_at > t) t = p.checked_at })
        return t ? t.slice(0, 16).replace("T", " ") : ""
    }

    function refresh() {
        try { installed = JSON.parse(nullos.read("null", ["list", "--json"]) || "[]") } catch (e) { pg.message = "Couldn't read the package list (null list --json)" }
        try { available = JSON.parse(nullos.read("null", ["list", "--available", "--json"]) || "[]") } catch (e) {}
        building = nullos.read("systemctl", ["is-active", "null-build"]).trim() === "active"
    }
    // run "null <args>" as the null-build service, with its output in /var/log/null-build.log
    function build(args) {
        if (building) return
        buildLine = "Waiting for your password…"
        nullos.start("build", "pkexec", ["/usr/bin/systemd-run", "--unit=null-build", "--collect", "sh", "-c",
                                         "/usr/bin/null --no-color " + args.join(" ") + " > " + log + " 2>&1"])
    }
    function lastLine() {
        var lines = nullos.readFile(log).split("\n").filter(function (l) { return l.trim().length > 0 })
        return lines.length ? lines[lines.length - 1] : ""
    }

    Component.onCompleted: refresh()
    Timer {   // follow a running build
        interval: 2000; repeat: true; running: pg.building
        onTriggered: {
            pg.buildLine = pg.lastLine()
            if (nullos.read("systemctl", ["is-active", "null-build"]).trim() !== "active") {
                pg.building = false
                var end = pg.lastLine()
                if (/error|failed|refus/i.test(end)) pg.message = "The build stopped: " + end + "  (full log: " + pg.log + ")"
                pg.buildLine = ""
                pg.refresh()
            }
        }
    }
    Connections {
        target: nullos
        function onDone(tag, code, out) {
            if (tag === "build") {
                if (code === 0) pg.building = true
                else { pg.buildLine = ""; if (code !== 126) pg.message = out }   // 126: password dialog cancelled
            } else if (tag === "myapp") {           // your own apps: no password, straight into ~/Applications
                pg.checking = ""
                if (code !== 0) pg.message = out.split("\n").filter(function (l) { return l.trim() }).slice(-1)[0] || "That didn't work"
                pg.refresh()
            } else if (tag === "check" || tag === "remove") {
                pg.checking = ""
                if (code !== 0 && code !== 126) pg.message = out.split("\n").slice(-1)[0]
                pg.refresh()
            }
        }
    }

    Section {
        title: "Updates"
        Row2 {
            label: pg.building ? "Working…" : pg.upgradable.length ? pg.upgradable.length + " update(s) ready to install" : "Everything is up to date"
            sub: pg.building ? pg.buildLine : pg.lastCheck ? "Last checked " + pg.lastCheck : "Not checked yet"
            QQC2.BusyIndicator { visible: pg.building || pg.checking === "check"; running: visible; Layout.preferredHeight: Kirigami.Units.iconSizes.medium }
            QQC2.Button {
                text: "Check for updates"
                icon.name: "view-refresh"
                enabled: !pg.building && pg.checking === ""
                onClicked: { pg.checking = "check"; nullos.start("check", "pkexec", ["/usr/bin/null", "update"]) }
            }
            QQC2.Button {
                visible: pg.upgradable.length > 0
                text: "Install updates"
                highlighted: true
                enabled: !pg.building
                onClicked: pg.build(["upgrade"])
            }
        }
        Repeater {
            model: pg.upgradable
            delegate: Row2 {
                required property var modelData
                label: modelData.name
                sub: modelData.version + "  →  " + modelData.recipe_version
            }
        }
        QQC2.Label {
            visible: pg.upstream.length > 0
            Layout.fillWidth: true; wrapMode: Text.WordWrap; opacity: 0.7
            text: "Newer versions are out upstream for " + pg.upstream.map(function (p) { return p.name + " (" + p.latest + ")" }).join(", ")
                  + ". They show up here once their recipes are updated."
        }
    }

    Section {
        title: "Your apps"
        visible: pg.apps.length > 0
        Repeater {
            model: pg.apps
            delegate: Row2 {
                required property var modelData
                label: modelData.name
                sub: modelData.version + (modelData.description ? "  ·  " + modelData.description : "")
                QQC2.Label { visible: !!modelData.user; text: "in ~/Applications"; opacity: 0.6; font: Kirigami.Theme.smallFont }
                QQC2.Button {
                    text: "Remove"
                    enabled: !pg.building && pg.checking === ""
                    onClicked: {
                        pg.checking = "remove"
                        if (modelData.user) nullos.start("myapp", "null", ["--no-color", "remove", modelData.name])
                        else nullos.start("remove", "pkexec", ["/usr/bin/null", "remove", modelData.name])
                    }
                }
            }
        }
    }

    Section {
        title: "Get apps"
        visible: pg.getApps.length > 0
        Repeater {
            model: pg.getApps
            delegate: Row2 {
                required property var modelData
                label: modelData.name
                sub: modelData.version + (modelData.description ? "  ·  " + modelData.description : "")
                QQC2.Button {
                    // apps are yours: they go straight into ~/Applications, no password
                    text: pg.checking === "install-" + modelData.name ? "Installing…" : "Install"
                    enabled: !pg.building && pg.checking === ""
                    onClicked: { pg.checking = "install-" + modelData.name; nullos.start("myapp", "null", ["--no-color", "install", modelData.name]) }
                }
            }
        }
    }

    Section {
        title: "System"
        Row2 {
            label: pg.installed.length + " packages installed"
            sub: "The base system, Qt, KDE and the rest"
            QQC2.Button { text: pg.showAll ? "Hide" : "Show all"; onClicked: pg.showAll = !pg.showAll }
        }
        Repeater {
            model: pg.showAll ? pg.installed : []
            delegate: Row2 {
                required property var modelData
                label: modelData.name
                sub: modelData.version + (modelData.source === "lfs-base" ? "  ·  base system" : "")
            }
        }
    }
}
