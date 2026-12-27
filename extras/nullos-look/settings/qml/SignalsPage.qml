// Bluetooth & Signals: what's on the air around this machine. Bluetooth devices (BlueZ)
// with their name, MAC address, maker, kind (classic or LE), band and signal; and the
// Wi-Fi access points (nmcli) with their MAC (BSSID), frequency, channel and band.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "Terse.js" as Terse

SettingsPage {
    id: pg
    title: "Bluetooth & Signals"
    note: "Every device and access point near this machine, with what identifies it."

    property var adapter: ({ present: false })
    property var devices: []
    property var aps: []
    property bool wifiScanning: false
    property string pending: ""          // the device path an action is running on

    function refreshBt() {
        adapter = nullos.btAdapter()
        var list = nullos.btDevices()
        // connected, then paired, then by signal; devices with no signal reading last
        list.sort(function (a, b) {
            return (b.connected - a.connected) || (b.paired - a.paired)
                || ((b.rssi === undefined ? -999 : b.rssi) - (a.rssi === undefined ? -999 : a.rssi))
        })
        devices = list
    }
    function scanWifi() {
        if (wifiScanning) return
        wifiScanning = true
        nullos.start("aps", "nmcli", ["-t", "-f", "IN-USE,SSID,BSSID,FREQ,CHAN,SIGNAL,SECURITY", "device", "wifi", "list", "--rescan", "auto"])
    }
    function band(mhz) { return mhz < 3000 ? "2.4 GHz" : mhz < 5925 ? "5 GHz" : "6 GHz" }
    // RSSI (dBm) to 0-4 bars: -55 and up is excellent, below -85 is barely there
    function bars(rssi) { return rssi === undefined ? -1 : rssi >= -55 ? 4 : rssi >= -67 ? 3 : rssi >= -75 ? 2 : rssi >= -85 ? 1 : 0 }

    Component.onCompleted: { refreshBt(); scanWifi() }
    // RSSI moves while scanning, so look every 3 s then; otherwise every 15 s (a device may appear
    // or connect). No adapter: only check now and then whether one arrived.
    Timer { interval: pg.adapter.discovering ? 3000 : 15000; repeat: true; running: true; onTriggered: pg.refreshBt() }
    Timer { interval: 20000; repeat: true; running: true; onTriggered: pg.scanWifi() }
    Component.onDestruction: if (adapter.discovering) nullos.btScan(false)              // don't leave a scan running

    Connections {
        target: nullos
        function onDone(tag, code, out) {
            if (tag === "bt") {
                pg.pending = ""
                if (code !== 0 && out) pg.message = out
                pg.refreshBt()
            } else if (tag === "aps") {
                pg.wifiScanning = false
                var list = []
                Terse.rows(out).forEach(function (r) {
                    var mhz = parseInt(r[3]) || 0
                    list.push({ inUse: r[0] === "*", ssid: r[1], bssid: r[2], mhz: mhz, chan: r[4],
                                signal: parseInt(r[5]) || 0, secure: r[6] !== "" && r[6] !== "--",
                                maker: nullos.vendor(r[2]) })
                })
                list.sort(function (a, b) { return (b.inUse - a.inUse) || (b.signal - a.signal) })
                pg.aps = list
            } else if (tag === "btsvc") {
                if (code !== 0 && code !== 126) pg.message = out
                pg.refreshBt()
            }
        }
    }

    // a small 4-bar meter; level -1 shows nothing
    component Meter: Row {
        property int level: -1
        spacing: 2
        visible: level >= 0
        Repeater {
            model: 4
            Rectangle {
                required property int index
                width: 4; height: 4 + index * 3
                anchors.bottom: parent.bottom
                radius: 1
                color: index < parent.parent.level ? Kirigami.Theme.highlightColor
                     : Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.2)
            }
        }
    }
    component Mono: QQC2.Label { font.family: "Null Mono"; font.pointSize: Kirigami.Theme.smallFont.pointSize; opacity: 0.75 }

    // ================= Bluetooth
    Section {
        title: "Bluetooth"
        Row2 {
            visible: !pg.adapter.present
            label: pg.adapter.service ? "No Bluetooth adapter found" : "The Bluetooth service isn't running"
            sub: pg.adapter.service ? "Plug in a Bluetooth adapter, or pass one through to this VM." : "It starts the adapter and lets apps use it."
            QQC2.Button {
                visible: !pg.adapter.service
                text: "Start Bluetooth"
                onClicked: nullos.start("btsvc", "pkexec", ["/usr/bin/systemctl", "enable", "--now", "bluetooth.service"])
            }
        }
        Row2 {
            visible: pg.adapter.present
            label: (pg.adapter.name || "Bluetooth") + (pg.adapter.powered ? "" : "  ·  off")
            sub: pg.adapter.address ? "This machine  ·  " + pg.adapter.address : ""
            QQC2.BusyIndicator { visible: !!pg.adapter.discovering; running: visible; Layout.preferredHeight: Kirigami.Units.iconSizes.medium }
            QQC2.Button {
                visible: !!pg.adapter.powered
                text: pg.adapter.discovering ? "Stop scanning" : "Scan"
                icon.name: pg.adapter.discovering ? "media-playback-stop" : "view-refresh"
                onClicked: nullos.btScan(!pg.adapter.discovering)
            }
            QQC2.Switch { checked: !!pg.adapter.powered; onToggled: nullos.btPower(checked) }
        }
        Repeater {
            model: pg.adapter.powered ? pg.devices : []
            delegate: ColumnLayout {
                id: devRow
                required property var modelData
                readonly property string label: modelData.alias || modelData.name || "Unknown device"
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing
                Kirigami.Separator { Layout.fillWidth: true; opacity: 0.5 }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.largeSpacing
                    Kirigami.Icon { source: modelData.icon || "bluetooth"; Layout.preferredWidth: Kirigami.Units.iconSizes.medium; Layout.preferredHeight: Layout.preferredWidth }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        QQC2.Label {
                            text: devRow.label + (modelData.connected ? "  ·  Connected" : modelData.paired ? "  ·  Paired" : "")
                            font.bold: modelData.connected
                            Layout.fillWidth: true; elide: Text.ElideRight
                        }
                        Mono {   // what identifies it
                            Layout.fillWidth: true; elide: Text.ElideRight
                            text: modelData.address + (modelData.addressType === "random" ? " (random)" : "")
                                  + (modelData.maker ? "  ·  " + modelData.maker : "")
                        }
                        Mono {   // the radio
                            Layout.fillWidth: true; elide: Text.ElideRight
                            text: (modelData.classic ? "Bluetooth Classic" : "Bluetooth LE") + "  ·  2.4 GHz (2402–2480 MHz)"
                                  + (modelData.rssi !== undefined ? "  ·  " + modelData.rssi + " dBm" : "")
                                  + (modelData.txPower !== undefined ? "  ·  tx " + modelData.txPower + " dBm" : "")
                        }
                    }
                    Meter { level: pg.bars(modelData.rssi) }
                    QQC2.Button {
                        visible: !modelData.paired
                        text: "Pair"
                        enabled: pg.pending === ""
                        onClicked: { pg.pending = modelData.path; nullos.btDevice(modelData.path, "pair") }
                    }
                    QQC2.Button {
                        visible: modelData.paired
                        text: modelData.connected ? "Disconnect" : "Connect"
                        enabled: pg.pending === ""
                        onClicked: { pg.pending = modelData.path; nullos.btDevice(modelData.path, modelData.connected ? "disconnect" : "connect") }
                    }
                    QQC2.ToolButton {
                        visible: modelData.paired
                        icon.name: "edit-delete"
                        enabled: pg.pending === ""
                        onClicked: { pg.pending = modelData.path; nullos.btDevice(modelData.path, "forget") }
                        QQC2.ToolTip.text: "Forget this device"; QQC2.ToolTip.visible: hovered
                        Accessible.name: "Forget " + devRow.label
                    }
                    QQC2.BusyIndicator { visible: pg.pending === modelData.path; running: visible; Layout.preferredHeight: Kirigami.Units.iconSizes.medium }
                }
            }
        }
        QQC2.Label {
            visible: pg.adapter.present && pg.adapter.powered && pg.devices.length === 0
            text: pg.adapter.discovering ? "Looking for devices…" : "No devices yet. Press Scan to look."
            opacity: 0.65
        }
        QQC2.Label {
            visible: pg.adapter.present && pg.devices.some(function (d) { return d.addressType === "random" })
            Layout.fillWidth: true; wrapMode: Text.WordWrap; opacity: 0.55; font: Kirigami.Theme.smallFont
            text: "A (random) address is one the device makes up for privacy and changes now and then, so it can't name a maker. The maker shown comes from what the device announces."
        }
    }

    // ================= Wi-Fi access points
    Section {
        title: "Wi-Fi access points"
        Row2 {
            label: pg.aps.length ? pg.aps.length + " nearby" : "None found"
            sub: pg.wifiScanning ? "Scanning…" : "Signal is NetworkManager's 0–100 reading"
            QQC2.ToolButton { icon.name: "view-refresh"; enabled: !pg.wifiScanning; onClicked: pg.scanWifi()
                QQC2.ToolTip.text: "Scan again"; QQC2.ToolTip.visible: hovered }
        }
        Repeater {
            model: pg.aps
            delegate: ColumnLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing
                Kirigami.Separator { Layout.fillWidth: true; opacity: 0.5 }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.largeSpacing
                    Kirigami.Icon { source: modelData.secure ? "network-wireless-encrypted" : "network-wireless"
                        Layout.preferredWidth: Kirigami.Units.iconSizes.medium; Layout.preferredHeight: Layout.preferredWidth }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        QQC2.Label { text: (modelData.ssid || "Hidden network") + (modelData.inUse ? "  ·  Connected" : ""); font.bold: modelData.inUse; Layout.fillWidth: true; elide: Text.ElideRight }
                        Mono { Layout.fillWidth: true; elide: Text.ElideRight; text: modelData.bssid + (modelData.maker ? "  ·  " + modelData.maker : "") }
                        Mono { Layout.fillWidth: true; elide: Text.ElideRight
                            text: pg.band(modelData.mhz) + "  ·  " + modelData.mhz + " MHz  ·  channel " + modelData.chan + (modelData.secure ? "" : "  ·  open") }
                    }
                    Meter { level: Math.min(4, Math.floor(modelData.signal / 20)) }
                    QQC2.Label { text: modelData.signal; font.family: "Null Mono"; Layout.preferredWidth: Kirigami.Units.gridUnit * 1.5; horizontalAlignment: Text.AlignRight }
                }
            }
        }
        QQC2.Label {
            visible: !pg.wifiScanning && pg.aps.length === 0
            Layout.fillWidth: true; wrapMode: Text.WordWrap; opacity: 0.65
            text: "No Wi-Fi adapter, or nothing in range. (A VirtualBox VM has no Wi-Fi of its own.)"
        }
    }
}
