// Installed: updates first (Update all), then your apps with Remove, Open and, for nullos
// apps, Go back a version.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

QQC2.ScrollView {
    id: sv
    contentWidth: availableWidth
    readonly property var others: root.installed.filter(function (a) { return !a.update }).sort(function (x, y) { return x.name.localeCompare(y.name) })
    function ago(t) {
        if (!t) return "Not checked for updates yet"
        var m = Math.round((Date.now() / 1000 - t) / 60)
        return "Checked for updates " + (m < 1 ? "just now" : m < 60 ? m + " minute" + (m === 1 ? "" : "s") + " ago"
                                       : Math.round(m / 60) + " hour" + (Math.round(m / 60) === 1 ? "" : "s") + " ago")
    }
    component Box: Rectangle {
        property alias content: col.data
        property bool warn: false
        Layout.fillWidth: true; Layout.leftMargin: 36; Layout.rightMargin: 36
        implicitHeight: col.implicitHeight
        radius: 12; color: Kirigami.Theme.backgroundColor; clip: true
        border.width: 1; border.color: warn ? "#ff2e8888" : Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.1)
        ColumnLayout { id: col; width: parent.width; spacing: 0 }
    }
    ColumnLayout {
        width: sv.availableWidth
        spacing: 20
        RowLayout {
            Layout.leftMargin: 36; Layout.rightMargin: 36; Layout.topMargin: 28
            Kirigami.Heading { text: "Installed"; level: 1; Layout.fillWidth: true }
            QQC2.Label { text: sv.ago(root.checked); opacity: 0.7 }
            QQC2.Button { text: root.checking ? "Checking…" : "Check now"; enabled: !root.checking && root.hasFlatpak; onClicked: root.checkUpdates() }
        }
        Box {
            visible: root.updates.length > 0
            warn: true
            content: [
                RowLayout {
                    Layout.fillWidth: true; Layout.margins: 14; Layout.leftMargin: 16
                    QQC2.Label { text: root.updates.length + " update" + (root.updates.length === 1 ? "" : "s"); font.weight: Font.DemiBold; Layout.fillWidth: true }
                    QQC2.Button { text: "Update all"; highlighted: true; onClicked: root.updateAll() }
                },
                Repeater {
                    model: root.updates
                    AppRow {
                        Layout.fillWidth: true; app: modelData
                        line: (modelData.installedVersion || "?") + " → " + (modelData.version || "newer")
                    }
                }
            ]
        }
        Box {
            Layout.bottomMargin: 36
            content: [
                QQC2.Label { text: "Your apps · " + root.installed.length; font.weight: Font.DemiBold; padding: 14; leftPadding: 16 },
                QQC2.Label {
                    visible: root.loaded && root.installed.length === 0
                    text: "No apps yet: find some on Discover"; opacity: 0.7; padding: 14; leftPadding: 16
                },
                Repeater {
                    model: sv.others
                    AppRow {
                        Layout.fillWidth: true; app: modelData; manage: true
                        line: "Up to date" + (modelData.installedVersion ? " · " + modelData.installedVersion : "")
                    }
                }
            ]
        }
    }
}
