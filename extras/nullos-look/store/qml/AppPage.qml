// One app: its header and main button, screenshots, about, and what it may use (its sandbox).
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

QQC2.ScrollView {
    id: sv
    contentWidth: availableWidth
    readonly property var app: root.byKey[root.appKey] || ({ key: root.appKey, id: root.appKey.split(":").pop(), name: root.appKey.split(":").pop(), source: root.appKey.split(":")[0], summary: "" })
    property var info: ({})
    property var perms: null          // [{name, detail}], or null while loading
    property bool permsKnown: true
    readonly property var nullPerms: ({
        "network": ["Network", "Can reach the internet"], "home": ["Your files", "Your home folder, never ~/.ssh or your keyrings"],
        "downloads": ["Downloads", "Only your Downloads folder"], "wayland": ["Wayland", "Shows its own windows"],
        "x11": ["X11", "Shows its own windows"], "audio": ["Sound", "Plays and records sound"], "gpu": ["GPU", "Faster drawing"],
        "camera": ["Camera", "Can use the camera"], "removable-media": ["USB drives", "Can open removable drives"],
        "desktop": ["Desktop", "File pickers, notifications and the tray"] })
    Component.onCompleted: {
        store.start("info", store.helper, ["info", root.appKey])
        if (app.source === "flathub") store.start("perms", store.helper, ["perms", app.id])
    }
    // a nullos app's sandbox comes with the catalog (which may still be loading)
    readonly property var nullSandbox: app.source !== "flathub" ? (app.sandbox || []).map(function (i) { var w = nullPerms[i] || [i, ""]; return { name: w[0], detail: w[1] } }) : null
    onNullSandboxChanged: if (nullSandbox !== null) perms = nullSandbox
    function allow(iface, on) { store.start("allow", store.helper, [app.github ? "ours-allow" : "community-allow", app.id, iface, on ? "on" : "off"]) }
    readonly property bool switchable: (app.source === "community" || !!app.github) && !!app.installed
    Connections {
        target: store
        function onDone(tag, code, output) {
            if (tag === "allow") { root.load(); return }
            try {
                if (tag === "info") sv.info = JSON.parse(output)
                if (tag === "perms") { var p = JSON.parse(output); sv.perms = p.perms; sv.permsKnown = p.known }
            } catch (e) { if (tag === "perms") { sv.perms = []; sv.permsKnown = false } }
        }
    }
    ColumnLayout {
        width: sv.availableWidth
        spacing: 22
        QQC2.Button { text: "‹ Back"; flat: true; Layout.leftMargin: 28; Layout.topMargin: 18; onClicked: root.appKey = "" }
        RowLayout {
            Layout.leftMargin: 36; Layout.rightMargin: 36
            spacing: 20
            AppIcon { size: 96; source: sv.app.icon || ""; name: sv.app.name || "" }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 6
                QQC2.Label { text: sv.app.name; font.pixelSize: 28; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.fillWidth: true }
                RowLayout {
                    spacing: 8
                    QQC2.Label { visible: !!sv.info.developer; text: "by " + (sv.info.developer || ""); opacity: 0.7 }
                    SourceTag { source: sv.app.source }
                    QQC2.Label {
                        opacity: 0.7
                        text: sv.app.installed ? "Installed " + (sv.app.installedVersion || "") + (sv.app.update && sv.app.version ? " · " + sv.app.version + " is out" : "")
                                               : (sv.app.version ? "Version " + sv.app.version : "")
                    }
                }
            }
            QQC2.Button {
                visible: !!sv.app.installed && sv.app.source === "null" && !sv.app.github
                text: "Go back a version"; enabled: !(root.jobs[sv.app.key]); onClicked: root.revert(sv.app)
            }
            QQC2.Button {
                visible: !!sv.app.installed
                text: "Remove"; enabled: !(root.jobs[sv.app.key]); onClicked: root.askRemove(sv.app)
            }
            ActionButton { app: sv.app; big: true }
        }
        Kirigami.InlineMessage {
            visible: sv.app.source === "community"
            Layout.fillWidth: true; Layout.leftMargin: 36; Layout.rightMargin: 36
            type: Kirigami.MessageType.Information
            text: "A community app: listed on AppImageHub and downloaded from its GitHub releases (" + (sv.app.repo || "") + "). "
                + "The Store checks each download against the checksum GitHub publishes, but nobody reviews these apps the way Flathub does. "
                + "It starts with no network and no access to your home folder: allow them below if it needs them."
        }
        // screenshots (from the listing; they load from the network)
        Flow {
            visible: (sv.info.screenshots || []).length > 0
            Layout.fillWidth: true; Layout.leftMargin: 36; Layout.rightMargin: 36
            spacing: 12
            Repeater {
                model: (sv.info.screenshots || []).slice(0, 4)
                Rectangle {
                    width: Math.min(420, (sv.availableWidth - 72 - 12) / 2); height: width * 0.625
                    radius: 10; color: Kirigami.Theme.alternateBackgroundColor; clip: true
                    Image { anchors.fill: parent; anchors.margins: 1; source: modelData; fillMode: Image.PreserveAspectFit; asynchronous: true }
                    QQC2.BusyIndicator { anchors.centerIn: parent; running: parent.children[0].status === Image.Loading }
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true; Layout.leftMargin: 36; Layout.rightMargin: 36; Layout.bottomMargin: 36
            spacing: 24
            ColumnLayout {
                Layout.fillWidth: true; Layout.preferredWidth: 2; Layout.alignment: Qt.AlignTop
                spacing: 10
                Kirigami.Heading { text: "About"; level: 3 }
                QQC2.Label {
                    Layout.fillWidth: true; wrapMode: Text.Wrap; lineHeight: 1.3
                    text: sv.info.description || sv.app.summary || "No description in the listing"
                }
                GridLayout {
                    columns: 2; columnSpacing: 20; rowSpacing: 6; Layout.topMargin: 8
                    QQC2.Label { text: "Source"; opacity: 0.6 }
                    QQC2.Label { text: sv.app.github ? "Null Labs · github.com/" + sv.app.repo : sv.app.source === "null" ? "nullos recipe · " + sv.app.id : sv.app.source === "community" ? "AppImageHub · github.com/" + (sv.app.repo || "") : "Flathub · " + sv.app.id }
                    QQC2.Label { text: "Installs to"; opacity: 0.6 }
                    QQC2.Label { text: "~/Applications/" + sv.app.name; font.family: "JetBrains Mono" }
                    QQC2.Label { visible: !!sv.info.license; text: "License"; opacity: 0.6 }
                    QQC2.Label { visible: !!sv.info.license; text: sv.info.license || "" }
                    QQC2.Label { visible: !!sv.info.homepage; text: "Website"; opacity: 0.6 }
                    QQC2.Label {
                        visible: !!sv.info.homepage
                        text: "<a href=\"" + sv.info.homepage + "\">" + (sv.info.homepage || "").replace(/^https?:\/\//, "") + "</a>"
                        onLinkActivated: function (link) { Qt.openUrlExternally(link) }
                    }
                }
            }
            Rectangle {
                Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.alignment: Qt.AlignTop
                implicitHeight: permCol.implicitHeight
                radius: 12; color: Kirigami.Theme.backgroundColor
                border.width: 1; border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.1)
                ColumnLayout {
                    id: permCol
                    width: parent.width; spacing: 0
                    QQC2.Label { text: "What it can use"; font.weight: Font.DemiBold; padding: 14; leftPadding: 16 }
                    QQC2.Label {
                        visible: sv.perms === null || sv.perms.length === 0
                        Layout.fillWidth: true; padding: 14; leftPadding: 16; wrapMode: Text.Wrap; opacity: 0.7
                        text: sv.perms === null ? "Checking…" : !sv.permsKnown ? "Couldn't read its permissions (it shows once it's installed, or with the network on)" : "Nothing outside its sandbox"
                    }
                    Repeater {
                        model: sv.perms || []
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 2
                            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Kirigami.Theme.textColor; opacity: 0.08 }
                            QQC2.Label { text: modelData.name; leftPadding: 16; topPadding: 10 }
                            QQC2.Label { text: modelData.detail; leftPadding: 16; rightPadding: 16; bottomPadding: 10; opacity: 0.7; font.pixelSize: 12; wrapMode: Text.Wrap; Layout.fillWidth: true }
                        }
                    }
                    Repeater {
                        model: sv.switchable ? [
                            { i: "network", t: "Allow the internet" }, { i: "home", t: "Allow your home folder" }, { i: "downloads", t: "Allow Downloads only" }] : []
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 0
                            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Kirigami.Theme.textColor; opacity: 0.08 }
                            QQC2.Switch {
                                Layout.fillWidth: true; Layout.margins: 8; Layout.leftMargin: 12
                                text: modelData.t
                                checked: (sv.app.sandbox || []).indexOf(modelData.i) >= 0
                                onToggled: sv.allow(modelData.i, checked)
                            }
                        }
                    }
                    Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Kirigami.Theme.textColor; opacity: 0.08 }
                    QQC2.Label {
                        text: sv.app.source === "community" || sv.app.github ? (sv.app.installed ? "Changes apply the next time it starts" : "Install it to change these")
                                                            : "Change these later in Settings › Permissions"
                        padding: 12; leftPadding: 16; opacity: 0.6; font.pixelSize: 12
                    }
                }
            }
        }
    }
}
