// Wi-Fi & Network: nearby networks (nmcli), joining with a password (NetworkManager over
// D-Bus, so the password is never on a command line), forgetting, and the wired link.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "Terse.js" as Terse

SettingsPage {
    id: pg
    title: "Wi-Fi & Network"

    property string wifiDev: ""        // e.g. wlan0; "" when the machine has no Wi-Fi
    property bool wifiOn: false
    property var networks: []          // {ssid, signal, secure, inUse, saved}
    property var wired: []             // {dev, state, conn, ip}
    property var saved: ({})           // saved Wi-Fi connection names
    property bool scanning: false
    property string joining: ""        // the network asking for a password
    property string working: ""        // the network being connected

    function refresh() {
        var devs = Terse.rows(nullos.read("nmcli", ["-t", "-f", "DEVICE,TYPE,STATE,CONNECTION", "device"]))
        var w = [], wd = ""
        devs.forEach(function (d) {
            if (d[1] === "wifi" && !wd) wd = d[0]
            if (d[1] === "ethernet") {
                var ip = Terse.rows(nullos.read("nmcli", ["-t", "-f", "IP4.ADDRESS", "device", "show", d[0]]))
                w.push({ dev: d[0], state: d[2], conn: d[3], ip: ip.length ? ip[0][1] : "" })
            }
        })
        wired = w; wifiDev = wd
        wifiOn = nullos.read("nmcli", ["-t", "radio", "wifi"]).trim() === "enabled"
        var s = {}
        Terse.rows(nullos.read("nmcli", ["-t", "-f", "NAME,TYPE", "connection", "show"])).forEach(function (c) {
            if (c[1] === "802-11-wireless") s[c[0]] = true
        })
        saved = s
        if (wifiDev && wifiOn) scan()
        else networks = []
    }
    function scan() {
        if (scanning) return
        scanning = true
        nullos.start("scan", "nmcli", ["-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "device", "wifi", "list", "--rescan", "auto"])
    }
    function connectTo(n) {
        if (n.saved || !n.secure) {
            working = n.ssid
            if (n.saved) nullos.start("wifi", "nmcli", ["--wait", "20", "connection", "up", "id", n.ssid])
            else nullos.start("wifi", "nmcli", ["--wait", "20", "device", "wifi", "connect", n.ssid])
        } else {
            joining = n.ssid
        }
    }
    function signalIcon(s) {
        return s > 75 ? "network-wireless-signal-excellent" : s > 50 ? "network-wireless-signal-good"
             : s > 25 ? "network-wireless-signal-ok" : "network-wireless-signal-weak"
    }

    Component.onCompleted: refresh()
    Timer { interval: 15000; running: true; repeat: true; onTriggered: pg.refresh() }

    Connections {
        target: nullos
        function onDone(tag, code, out) {
            if (tag === "scan") {
                pg.scanning = false
                var seen = {}, list = []
                Terse.rows(out).forEach(function (r) {
                    var ssid = r[1]
                    if (!ssid || seen[ssid]) return            // hidden networks, and one row per name
                    seen[ssid] = true
                    list.push({ ssid: ssid, signal: parseInt(r[2]) || 0, secure: r[3] !== "" && r[3] !== "--",
                                inUse: r[0] === "*", saved: !!pg.saved[ssid] })
                })
                list.sort(function (a, b) { return (b.inUse - a.inUse) || (b.signal - a.signal) })
                pg.networks = list
            } else if (tag === "wifi" || tag === "net") {
                pg.working = ""
                if (code !== 0) pg.message = out || "That didn't work"
                pg.refresh()
            }
        }
    }

    Section {
        title: "Wi-Fi"
        visible: pg.wifiDev !== ""
        Row2 {
            label: pg.wifiOn ? "On" : "Off"
            sub: pg.scanning ? "Looking for networks…" : ""
            QQC2.ToolButton { icon.name: "view-refresh"; visible: pg.wifiOn; enabled: !pg.scanning; onClicked: pg.scan()
                QQC2.ToolTip.text: "Look again"; QQC2.ToolTip.visible: hovered }
            QQC2.Switch {
                checked: pg.wifiOn
                onToggled: nullos.start("net", "nmcli", ["radio", "wifi", checked ? "on" : "off"])
            }
        }
        Repeater {
            model: pg.networks
            delegate: ColumnLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing
                Kirigami.Separator { Layout.fillWidth: true; opacity: 0.5 }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.largeSpacing
                    Kirigami.Icon { source: pg.signalIcon(modelData.signal); Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium; Layout.preferredHeight: Layout.preferredWidth }
                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 0
                        QQC2.Label { text: modelData.ssid; font.bold: modelData.inUse; Layout.fillWidth: true; elide: Text.ElideRight }
                        QQC2.Label {
                            opacity: 0.65; font: Kirigami.Theme.smallFont
                            text: pg.working === modelData.ssid ? "Connecting…"
                                : [modelData.inUse ? "Connected" : "", modelData.saved && !modelData.inUse ? "Saved" : "",
                                   modelData.secure ? "Secured" : "Open"].filter(function (t) { return t }).join(" · ")
                        }
                    }
                    QQC2.Button {
                        visible: !modelData.inUse && pg.joining !== modelData.ssid
                        enabled: pg.working === ""
                        text: "Connect"
                        onClicked: pg.connectTo(modelData)
                    }
                    QQC2.Button {
                        visible: modelData.inUse
                        text: "Disconnect"
                        onClicked: nullos.start("net", "nmcli", ["device", "disconnect", pg.wifiDev])
                    }
                    QQC2.ToolButton {
                        visible: modelData.saved
                        icon.name: "edit-delete"
                        onClicked: nullos.start("net", "nmcli", ["connection", "delete", "id", modelData.ssid])
                        QQC2.ToolTip.text: "Forget this network"; QQC2.ToolTip.visible: hovered
                        Accessible.name: "Forget " + modelData.ssid
                    }
                }
                RowLayout {   // the password, only for the network you're joining
                    visible: pg.joining === modelData.ssid
                    Layout.fillWidth: true
                    Layout.leftMargin: Kirigami.Units.iconSizes.smallMedium + Kirigami.Units.largeSpacing
                    Kirigami.PasswordField {
                        id: pw
                        Layout.fillWidth: true
                        placeholderText: "Password for " + modelData.ssid
                        onAccepted: join.clicked()
                        onVisibleChanged: if (visible) forceActiveFocus(); else text = ""
                    }
                    QQC2.Button {
                        id: join
                        text: "Join"
                        enabled: pw.text.length >= 8
                        onClicked: {
                            pg.working = modelData.ssid; pg.joining = ""
                            nullos.joinWifi(pg.wifiDev, modelData.ssid, pw.text)
                            pw.text = ""
                        }
                    }
                    QQC2.Button { text: "Cancel"; onClicked: pg.joining = "" }
                }
            }
        }
        QQC2.Label {
            visible: pg.wifiOn && !pg.scanning && pg.networks.length === 0
            text: "No networks found"; opacity: 0.65
        }
    }

    Section {
        title: "Wired"
        visible: pg.wired.length > 0
        Repeater {
            model: pg.wired
            delegate: Row2 {
                required property var modelData
                label: modelData.dev + (modelData.conn && modelData.conn !== "--" ? "  ·  " + modelData.conn : "")
                sub: modelData.state === "connected" ? "Connected" + (modelData.ip ? "  ·  " + modelData.ip : "")
                   : modelData.state === "unavailable" ? "Cable unplugged" : modelData.state
                Kirigami.Icon { source: modelData.state === "connected" ? "network-wired-activated" : "network-wired"
                    Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium; Layout.preferredHeight: Layout.preferredWidth }
            }
        }
    }

    QQC2.Label {
        visible: pg.wifiDev === "" && pg.wired.length === 0
        text: "No network devices found. Is NetworkManager running?"
        opacity: 0.7
    }
}
