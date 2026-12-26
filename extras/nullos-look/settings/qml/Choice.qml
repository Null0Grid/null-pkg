// a tile you pick from: a little drawing over a name, outlined in the accent when chosen
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

QQC2.AbstractButton {
    id: ch
    property bool current: false
    property string name
    property string blurb
    default property alias art: artBox.data
    Layout.fillWidth: true
    Layout.preferredWidth: 1
    enabled: !nullos.busy
    Accessible.name: name + (current ? ", selected" : "")
    contentItem: ColumnLayout {
        spacing: Kirigami.Units.smallSpacing
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: width * 10 / 16
            radius: 8
            color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06)
            border.width: ch.current ? 3 : 1
            border.color: ch.current ? Kirigami.Theme.highlightColor
                        : (ch.hovered ? Kirigami.Theme.textColor : Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.2))
            Item { id: artBox; anchors.fill: parent; anchors.margins: ch.current ? 5 : 3; clip: true }
        }
        RowLayout {
            spacing: Kirigami.Units.smallSpacing
            Kirigami.Icon { source: "checkmark"; visible: ch.current; color: Kirigami.Theme.highlightColor
                Layout.preferredWidth: Kirigami.Units.iconSizes.small; Layout.preferredHeight: Kirigami.Units.iconSizes.small }
            QQC2.Label { text: ch.name; font.bold: true }
        }
        QQC2.Label { Layout.fillWidth: true; text: ch.blurb; visible: text.length > 0; wrapMode: Text.WordWrap; opacity: 0.7 }
    }
}
