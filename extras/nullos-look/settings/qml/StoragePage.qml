// Storage: how full each drive is (df), what takes room in your home folder (du, in the
// background), the drives plugged in (lsblk), and clearing the Trash and caches.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

SettingsPage {
    id: pg
    title: "Storage"
    property var volumes: []      // [{source, fstype, size, used, avail, target}]
    property var disks: []        // lsblk disks with their partitions
    property var usage: []        // [{name, path, bytes}] biggest first
    property bool measuring: false
    readonly property string h: nullos.home
    readonly property var places: [
        ["Apps", h + "/Applications"], ["App data", h + "/.var"], ["Downloads", h + "/Downloads"],
        ["Documents", h + "/Documents"], ["Pictures", h + "/Pictures"], ["Videos", h + "/Videos"],
        ["Music", h + "/Music"], ["Desktop", h + "/Desktop"], ["Cache", h + "/.cache"], ["Trash", h + "/.local/share/Trash"]]

    function bytes(b) {
        var u = ["B", "KB", "MB", "GB", "TB"], i = 0
        while (b >= 1000 && i < u.length - 1) { b /= 1000; i++ }
        return (i === 0 || b >= 100 ? Math.round(b) : b.toFixed(1)) + " " + u[i]
    }
    function refresh() {
        var out = nullos.read("df", ["-B1", "--output=source,fstype,size,used,avail,target", "-x", "tmpfs", "-x", "devtmpfs",
                                     "-x", "efivarfs", "-x", "squashfs", "-x", "overlay"]).split("\n").slice(1)
        var seen = {}
        volumes = out.map(function (l) { return l.trim().split(/\s+/) })
                     .filter(function (f) { return f.length >= 6 && f[0].indexOf("/dev/") === 0 && !seen[f[0]] && (seen[f[0]] = true) })
                     .map(function (f) { return { source: f[0], fstype: f[1], size: +f[2], used: Math.max(+f[3], +f[2] - +f[4]), avail: +f[4], target: f.slice(5).join(" ") } })
        var j = nullos.read("lsblk", ["-J", "-b", "-o", "NAME,SIZE,TYPE,MOUNTPOINT,LABEL,RM,MODEL,FSTYPE,PATH"])
        try { disks = JSON.parse(j).blockdevices.filter(function (d) { return d.type === "disk" && d.size > 0 }) } catch (e) { disks = [] }
        measure()
    }
    function measure() {
        measuring = true
        nullos.start("du", "sh", ["-c", "for d in \"$@\"; do [ -e \"$d\" ] && du -sxB1 \"$d\" 2>/dev/null | tail -1; done; true", "sh"]
            .concat(places.map(function (p) { return p[1] })))
    }
    function nameOfPath(path) { for (var i = 0; i < places.length; i++) if (places[i][1] === path) return places[i][0]; return path }
    function usageOf(path) { for (var i = 0; i < usage.length; i++) if (usage[i].path === path) return usage[i].bytes; return 0 }

    Component.onCompleted: refresh()
    Connections {
        target: nullos
        function onDone(tag, code, out) {
            if (tag === "du") {
                pg.measuring = false
                pg.usage = out.split("\n").map(function (l) { var m = l.match(/^(\d+)\s+(.+)$/); return m ? { name: pg.nameOfPath(m[2]), path: m[2], bytes: +m[1] } : null })
                              .filter(function (u) { return u && u.bytes > 0 }).sort(function (a, b) { return b.bytes - a.bytes })
            } else if (tag === "clean" || tag === "eject") {
                if (code !== 0) pg.message = out
                pg.refresh()
            } else if (tag === "open" && code !== 0) pg.message = out
        }
    }

    Section {
        title: "Drives in use"
        Repeater {
            model: pg.volumes
            delegate: ColumnLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing
                RowLayout {
                    QQC2.Label { text: modelData.target === "/" ? "System (/)" : modelData.target; font.bold: true; Layout.fillWidth: true; elide: Text.ElideMiddle }
                    QQC2.Label { text: pg.bytes(modelData.avail) + " free of " + pg.bytes(modelData.size); opacity: 0.7 }
                }
                QQC2.ProgressBar {
                    Layout.fillWidth: true
                    value: modelData.size > 0 ? modelData.used / modelData.size : 0
                }
                QQC2.Label { text: modelData.source + " · " + modelData.fstype + " · " + Math.round(modelData.size > 0 ? modelData.used * 100 / modelData.size : 0) + "% used" + (modelData.size > 0 && modelData.avail / modelData.size < 0.1 ? " · almost full" : ""); opacity: 0.6; font: Kirigami.Theme.smallFont }
            }
        }
    }

    Section {
        title: "Your home folder"
        QQC2.Label { visible: pg.measuring; text: "Measuring…"; opacity: 0.7 }
        Repeater {
            model: pg.usage
            delegate: Row2 {
                required property var modelData
                label: modelData.name
                sub: modelData.path.replace(pg.h, "~")
                QQC2.ProgressBar { Layout.preferredWidth: Kirigami.Units.gridUnit * 8; value: pg.usage.length ? modelData.bytes / pg.usage[0].bytes : 0 }
                QQC2.Label { text: pg.bytes(modelData.bytes); Layout.preferredWidth: Kirigami.Units.gridUnit * 4; horizontalAlignment: Text.AlignRight }
            }
        }
    }

    Section {
        title: "Free up space"
        Row2 {
            label: "Empty the Trash"
            sub: pg.usageOf(pg.h + "/.local/share/Trash") > 0 ? pg.bytes(pg.usageOf(pg.h + "/.local/share/Trash")) : "Already empty"
            QQC2.Button { text: "Empty"; icon.name: "trash-empty"; enabled: pg.usageOf(pg.h + "/.local/share/Trash") > 8192; onClicked: confirmTrash.open() }
        }
        Row2 {
            label: "Clear caches"
            sub: "Picture previews and your apps' downloads. They come back when needed"
            QQC2.Button {
                text: "Clear"
                icon.name: "edit-clear"
                onClicked: nullos.start("clean", "sh", ["-c", "rm -rf \"$HOME/.cache/thumbnails\" \"$HOME/.cache/null/src\""])
            }
        }
    }

    Section {
        title: "Drives"
        Repeater {
            model: pg.disks
            delegate: ColumnLayout {
                id: disk
                required property var modelData
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing
                Row2 {
                    label: (modelData.model || modelData.name).trim() + (modelData.rm ? "  (removable)" : "")
                    sub: modelData.path + " · " + pg.bytes(modelData.size)
                    QQC2.Button {
                        visible: !!modelData.rm && nullos.exists("/usr/bin/udisksctl")
                        text: "Eject"
                        icon.name: "media-eject"
                        onClicked: nullos.start("eject", "sh", ["-c", "for p in $(lsblk -nro PATH,MOUNTPOINT \"$1\" | awk '$2!=\"\"{print $1}'); do udisksctl unmount -b \"$p\" || exit 1; done; udisksctl power-off -b \"$1\"", "sh", disk.modelData.path])
                    }
                }
                Repeater {
                    model: disk.modelData.children || []
                    delegate: Row2 {
                        required property var modelData
                        Layout.leftMargin: Kirigami.Units.gridUnit
                        label: (modelData.label || modelData.name) + (modelData.fstype ? " · " + modelData.fstype : "")
                        sub: pg.bytes(modelData.size) + (modelData.mountpoint ? " · at " + modelData.mountpoint : " · not open")
                        QQC2.Button {
                            visible: !!modelData.mountpoint && modelData.mountpoint !== "[SWAP]"
                            text: "Open"
                            onClicked: nullos.start("open", "xdg-open", [modelData.mountpoint])
                        }
                    }
                }
            }
        }
    }

    QQC2.Dialog {
        id: confirmTrash
        parent: QQC2.Overlay.overlay
        x: parent ? Math.round((parent.width - width) / 2) : 0
        y: parent ? Math.round((parent.height - height) / 3) : 0
        modal: true
        title: "Empty the Trash?"
        contentHeight: trashText.implicitHeight
        QQC2.Label { id: trashText; text: "Everything in the Trash is deleted for good." }
        footer: QQC2.DialogButtonBox {
            QQC2.Button { text: "Cancel"; QQC2.DialogButtonBox.buttonRole: QQC2.DialogButtonBox.RejectRole }
            QQC2.Button { text: "Empty the Trash"; QQC2.DialogButtonBox.buttonRole: QQC2.DialogButtonBox.AcceptRole }
        }
        onAccepted: nullos.start("clean", "sh", ["-c", "T=\"$HOME/.local/share/Trash\"; rm -rf \"$T/files\" \"$T/info\" \"$T/directorysizes\" && mkdir -p \"$T/files\" \"$T/info\""])
    }
}
