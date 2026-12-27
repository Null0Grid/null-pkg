// Autostart: apps that open when you sign in.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

SettingsPage {
    id: pg
    title: "Autostart"
    note: "Apps that open by themselves when you sign in."
    property var entries: []
    property var all: []
    property bool showSystem: false

    readonly property var mine: entries.filter(function (e) { return !e.system })
    readonly property var system: entries.filter(function (e) { return e.system && !e.internal })

    function refresh() {
        entries = nullos.autostart().sort(function (a, b) { return (a.name || a.id).localeCompare(b.name || b.id) })
        if (all.length === 0) all = nullos.apps().sort(function (a, b) { return a.name.localeCompare(b.name) })
    }
    Component.onCompleted: refresh()

    component Entry: Row2 {
        property var e
        label: e.name || e.id
        sub: e.comment || e.exec || ""
        Kirigami.Icon { source: e.icon || "application-x-executable"; Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium; Layout.preferredHeight: Layout.preferredWidth }
        QQC2.ToolButton {
            visible: !e.system
            icon.name: "edit-delete"
            onClicked: { nullos.autostartRemove(e.id); pg.refresh() }
            QQC2.ToolTip.text: "Remove from autostart"; QQC2.ToolTip.visible: hovered
            Accessible.name: "Remove " + (e.name || e.id)
        }
        QQC2.Switch {
            checked: !!e.enabled
            onToggled: { if (!nullos.autostartSet(e.id, checked)) pg.message = "Couldn't change " + (e.name || e.id); pg.refresh() }
            Accessible.name: (e.name || e.id) + " opens at sign-in"
        }
    }

    Section {
        title: "Your apps"
        Repeater { model: pg.mine; delegate: Entry { required property var modelData; e: modelData } }
        QQC2.Label { visible: pg.mine.length === 0; text: "Nothing yet"; opacity: 0.6 }
        RowLayout {
            Layout.fillWidth: true
            QQC2.ComboBox { id: add; Layout.fillWidth: true; model: pg.all.map(function (a) { return a.name }); displayText: currentIndex < 0 ? "Choose an app" : currentText; currentIndex: -1 }
            QQC2.Button {
                text: "Add"; icon.name: "list-add"
                enabled: add.currentIndex >= 0
                onClicked: { if (!nullos.autostartAdd(pg.all[add.currentIndex].path)) pg.message = "Couldn't add that app"; add.currentIndex = -1; pg.refresh() }
            }
        }
    }

    Section {
        title: "System services"
        Row2 {
            label: pg.system.length + " start with every sign-in"
            sub: "Parts of the desktop and background helpers"
            QQC2.Button { text: pg.showSystem ? "Hide" : "Show"; onClicked: pg.showSystem = !pg.showSystem }
        }
        Repeater { model: pg.showSystem ? pg.system : []; delegate: Entry { required property var modelData; e: modelData } }
    }
}
