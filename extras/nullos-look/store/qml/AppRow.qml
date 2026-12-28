// One app in a list (Search, Installed): icon, name and tag, a line under it, its buttons.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

QQC2.ItemDelegate {
    id: row
    property var app: ({})
    property string line: app.summary || ""
    property bool manage: false          // Installed: Go back a version / Remove / Open
    width: ListView.view ? ListView.view.width : implicitWidth
    padding: 12; leftPadding: 16; rightPadding: 16
    background: Rectangle {
        color: row.hovered ? Kirigami.Theme.alternateBackgroundColor : "transparent"
        Rectangle { anchors.top: parent.top; width: parent.width; height: 1; color: Kirigami.Theme.textColor; opacity: 0.08 }
    }
    contentItem: RowLayout {
        spacing: 14
        AppIcon { size: 40; source: row.app.icon || ""; name: row.app.name || "" }
        ColumnLayout {
            Layout.fillWidth: true; spacing: 2
            RowLayout {
                spacing: 8
                QQC2.Label { text: row.app.name || ""; font.pixelSize: 15; font.weight: Font.Medium; elide: Text.ElideRight; Layout.maximumWidth: row.width * 0.4 }
                SourceTag { source: row.app.source || "flathub" }
            }
            QQC2.Label { text: row.line; opacity: 0.7; font.pixelSize: 12; elide: Text.ElideRight; Layout.fillWidth: true }
        }
        QQC2.Button {
            visible: row.manage && row.app.source === "null" && !row.app.github
            text: "Go back a version"; font.pixelSize: 13
            enabled: !(root.jobs[row.app.key])
            onClicked: root.revert(row.app)
        }
        QQC2.Button {
            visible: row.manage
            text: "Remove"; font.pixelSize: 13
            enabled: !(root.jobs[row.app.key])
            onClicked: root.askRemove(row.app)
        }
        ActionButton { app: row.app }
    }
    onClicked: root.showApp(app.key)
}
