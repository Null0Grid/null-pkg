// About: nullos and this machine, and the computer's name (hostnamectl).
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

SettingsPage {
    id: pg
    title: "About"
    property var info: ({})

    function osField(text, key) {
        var m = text.match(new RegExp("^" + key + "=\"?([^\"\\n]*)\"?", "m"))
        return m ? m[1] : ""
    }
    function refresh() {
        var os = nullos.readFile("/etc/os-release")
        var cpu = nullos.readFile("/proc/cpuinfo")
        var model = (cpu.match(/^model name\s*:\s*(.*)$/m) || [])[1] || "Unknown"
        var cores = (cpu.match(/^processor\s*:/mg) || []).length
        var memKb = parseInt((nullos.readFile("/proc/meminfo").match(/^MemTotal:\s*(\d+)/m) || [])[1]) || 0
        var df = nullos.read("df", ["-h", "--output=size,avail", "/"]).trim().split("\n").pop().trim().split(/\s+/)
        info = {
            name: osField(os, "NAME") || "nullos",
            version: osField(os, "VERSION") || osField(os, "VERSION_ID"),
            pretty: osField(os, "PRETTY_NAME"),
            host: nullos.readFile("/etc/hostname").trim(),
            kernel: nullos.read("uname", ["-r"]).trim(),
            plasma: nullos.read("plasmashell", ["--version"]).trim().replace(/^plasmashell\s*/, ""),
            qt: nullos.read("qtpaths6", ["--qt-version"]).trim(),
            nul: nullos.read("null", ["--version"]).trim().replace(/^null\s*/, ""),
            cpu: model.replace(/\s+/g, " ") + (cores ? "  ·  " + cores + " threads" : ""),
            mem: memKb ? (memKb / 1048576).toFixed(1) + " GB" : "",
            disk: df.length === 2 ? df[1] + " free of " + df[0] : ""
        }
    }
    Component.onCompleted: refresh()
    Connections {
        target: nullos
        function onDone(tag, code, out) {
            if (tag !== "host") return
            if (code !== 0 && code !== 126) pg.message = out
            pg.refresh()
        }
    }

    RowLayout {
        spacing: Kirigami.Units.largeSpacing * 2
        Kirigami.Icon { source: "nullos-start"; Layout.preferredWidth: Kirigami.Units.iconSizes.enormous; Layout.preferredHeight: Layout.preferredWidth }
        ColumnLayout {
            Kirigami.Heading { text: pg.info.name || "nullos"; level: 1 }
            QQC2.Label { text: pg.info.pretty || pg.info.version || ""; opacity: 0.8 }
            QQC2.Label { text: "Built from scratch on Linux From Scratch"; opacity: 0.6 }
        }
    }

    Section {
        title: "This computer"
        RowLayout {
            Layout.fillWidth: true
            QQC2.Label { text: "Name"; Layout.preferredWidth: Kirigami.Units.gridUnit * 8 }
            QQC2.TextField { id: host; Layout.fillWidth: true; text: pg.info.host || "" }
            QQC2.Button {
                text: "Rename"
                enabled: host.text !== pg.info.host && /^[A-Za-z0-9][A-Za-z0-9-]{0,62}$/.test(host.text)
                onClicked: nullos.start("host", "pkexec", ["/usr/bin/hostnamectl", "set-hostname", host.text])
            }
        }
        Repeater {
            model: [ ["Processor", pg.info.cpu], ["Memory", pg.info.mem], ["Disk", pg.info.disk] ]
            delegate: RowLayout {
                required property var modelData
                Layout.fillWidth: true
                QQC2.Label { text: modelData[0]; Layout.preferredWidth: Kirigami.Units.gridUnit * 8; opacity: 0.7 }
                QQC2.Label { text: modelData[1] || "—"; Layout.fillWidth: true; wrapMode: Text.WordWrap }
            }
        }
    }

    Section {
        title: "Software"
        Repeater {
            model: [ ["nullos", pg.info.version], ["Linux kernel", pg.info.kernel], ["KDE Plasma", pg.info.plasma],
                     ["Qt", pg.info.qt], ["null package manager", pg.info.nul] ]
            delegate: RowLayout {
                required property var modelData
                Layout.fillWidth: true
                QQC2.Label { text: modelData[0]; Layout.preferredWidth: Kirigami.Units.gridUnit * 8; opacity: 0.7 }
                QQC2.Label { text: modelData[1] || "—"; Layout.fillWidth: true }
            }
        }
    }
}
