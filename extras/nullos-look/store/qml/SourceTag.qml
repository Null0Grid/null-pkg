// "nullos" or "Flathub": where an app comes from.
import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

Rectangle {
    property string source: "flathub"
    readonly property bool ours: source === "null"
    readonly property bool community: source === "community"
    implicitWidth: label.implicitWidth + 14; implicitHeight: label.implicitHeight + 4
    radius: height / 2
    color: ours ? Qt.rgba(Kirigami.Theme.highlightColor.r, Kirigami.Theme.highlightColor.g, Kirigami.Theme.highlightColor.b, 0.15)
         : community ? Qt.rgba(1, 0.18, 0.53, 0.16)
                : Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.12)
    QQC2.Label {
        id: label
        anchors.centerIn: parent
        text: parent.ours ? "nullos" : parent.community ? "Community" : "Flathub"
        font.family: "JetBrains Mono"; font.pixelSize: 11
        color: parent.ours ? Kirigami.Theme.highlightColor : parent.community ? "#ff5fa2" : Kirigami.Theme.textColor
    }
}
