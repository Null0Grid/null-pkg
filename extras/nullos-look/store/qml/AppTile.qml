// A big app tile (Home): icon over name, what it is and where it comes from.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

QQC2.ItemDelegate {
    id: tile
    property var app: ({})
    implicitWidth: 170; implicitHeight: 172
    padding: 16
    background: Rectangle {
        radius: 12
        color: tile.hovered ? Kirigami.Theme.alternateBackgroundColor : Kirigami.Theme.backgroundColor
        border.width: 1
        border.color: tile.activeFocus ? Kirigami.Theme.highlightColor : Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.1)
    }
    contentItem: ColumnLayout {
        spacing: 10
        AppIcon { size: 60; source: tile.app.icon || ""; name: tile.app.name || "" }
        ColumnLayout {
            spacing: 2
            QQC2.Label { text: tile.app.name || ""; font.pixelSize: 15; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.fillWidth: true }
            QQC2.Label { text: tile.app.summary || ""; opacity: 0.7; font.pixelSize: 12; elide: Text.ElideRight; Layout.fillWidth: true }
        }
        SourceTag { source: tile.app.source || "flathub" }
        Item { Layout.fillHeight: true }
    }
    Accessible.name: (app.name || "") + ", " + (app.source === "null" ? "nullos" : "Flathub")
    onClicked: root.showApp(app.key)
}
