// Printers: through CUPS (lpstat, lpoptions, lp, cancel; lpadmin with pkexec to add or remove).
// Modern printers need no driver (IPP Everywhere). Without CUPS the page offers to install it.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

SettingsPage {
    id: pg
    title: "Printers"
    property bool hasCups: false
    property bool canInstall: false
    property var printers: []     // [{name, state}]
    property string def: ""
    property var jobs: []         // [{id, printer, size}]
    property bool busy: false

    function refresh() {
        hasCups = nullos.exists("/usr/bin/lpstat")
        canInstall = !hasCups && nullos.exists("/var/lib/null/recipes/printing.toml")
        if (!hasCups) return
        def = (nullos.read("lpstat", ["-d"]).match(/:\s*(\S+)/) || [, ""])[1]
        printers = nullos.read("lpstat", ["-p"]).split("\n").map(function (l) {
            var m = l.match(/^printer (\S+) (?:is )?(.*?)(?:\.|$)/)
            return m ? { name: m[1], state: m[2].indexOf("idle") >= 0 ? "Ready" : m[2].indexOf("disabled") >= 0 ? "Paused" : "Printing" } : null
        }).filter(function (p) { return p })
        jobs = nullos.read("lpstat", ["-o"]).split("\n").map(function (l) {
            var m = l.match(/^((\S+)-\d+)\s+\S+\s+(\d+)/)
            return m ? { id: m[1], printer: m[2], size: +m[3] } : null
        }).filter(function (j) { return j })
        // CUPS starts when something asks for it, so ask it (lpstat -r) instead of looking for cupsd
        if (!printers.length && nullos.read("lpstat", ["-r"]).indexOf("not running") >= 0) note = "The printing service isn't running. Start it with: sudo systemctl enable --now cups.socket cups"
        else note = ""
    }
    function run(cmd, args) { busy = true; nullos.start("print", cmd, args) }
    Component.onCompleted: refresh()
    Connections {
        target: nullos
        function onDone(tag, code, out) {
            if (tag === "print" || tag === "install") { pg.busy = false; if (code !== 0) pg.message = out || "That didn't work"; pg.refresh() }
            else if (tag === "web" && code !== 0) pg.message = out
        }
    }

    Section {
        visible: !pg.hasCups
        Row2 {
            label: "Printing isn't installed yet"
            sub: pg.canInstall ? "Installs CUPS, the printing service, with its filters and Ghostscript. Builds from source: allow an hour or two. Most printers made since 2015 work without a driver"
                               : "Update null's recipes first (sudo install -m644 recipes/*.toml /var/lib/null/recipes/), then come back here"
            QQC2.Button {
                visible: pg.canInstall
                text: pg.busy ? "Installing…" : "Install printing"
                enabled: !pg.busy
                onClicked: { pg.busy = true; nullos.start("install", "pkexec", ["/usr/bin/null", "install", "printing"]) }
            }
        }
    }

    Section {
        title: "Printers"
        visible: pg.hasCups
        QQC2.Label { visible: !pg.printers.length; text: "No printers yet"; opacity: 0.7 }
        Repeater {
            model: pg.printers
            delegate: Row2 {
                required property var modelData
                label: modelData.name.replace(/_/g, " ")
                sub: modelData.state + (modelData.name === pg.def ? " · Default" : "")
                QQC2.Button { visible: modelData.name !== pg.def; text: "Make default"; enabled: !pg.busy; onClicked: pg.run("lpoptions", ["-d", modelData.name]) }
                QQC2.Button { text: "Test page"; enabled: !pg.busy; onClicked: pg.run("lp", ["-d", modelData.name, "/usr/share/cups/data/testprint"]) }
                QQC2.Button {
                    icon.name: "list-remove"
                    enabled: !pg.busy
                    QQC2.ToolTip.text: "Remove"; QQC2.ToolTip.visible: hovered
                    onClicked: pg.run("pkexec", ["/usr/sbin/lpadmin", "-x", modelData.name])
                }
            }
        }
        Row2 {
            label: "Add a network printer"
            sub: "Its address, like 192.168.1.40 or printer.local"
            QQC2.TextField { id: addr; placeholderText: "Address"; Layout.preferredWidth: Kirigami.Units.gridUnit * 9 }
            QQC2.Button {
                text: "Add"
                enabled: !pg.busy && /^[A-Za-z0-9.:\-\[\]]+$/.test(addr.text)
                onClicked: {
                    var name = addr.text.replace(/[^A-Za-z0-9]+/g, "_")
                    pg.run("pkexec", ["/usr/sbin/lpadmin", "-p", name, "-E", "-v", "ipp://" + addr.text + "/ipp/print", "-m", "everywhere"])
                }
            }
        }
        Row2 {
            label: "More options"
            sub: "USB printers, drivers and sharing, in the CUPS page"
            QQC2.Button { text: "Open"; onClicked: Qt.openUrlExternally("http://localhost:631/printers") }
        }
    }

    Section {
        title: "Waiting to print"
        visible: pg.hasCups && pg.jobs.length > 0
        Repeater {
            model: pg.jobs
            delegate: Row2 {
                required property var modelData
                label: modelData.id
                sub: "On " + modelData.printer.replace(/_/g, " ")
                QQC2.Button { text: "Cancel"; enabled: !pg.busy; onClicked: pg.run("cancel", [modelData.id]) }
            }
        }
    }
}
