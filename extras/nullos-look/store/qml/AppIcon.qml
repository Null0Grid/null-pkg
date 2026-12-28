// An app's icon: the listing's picture, a theme icon, or the app's first letter on a tint.
import QtQuick
import org.kde.kirigami as Kirigami

Rectangle {
    id: box
    property string source: ""
    property string name: ""
    property int size: 44
    width: size; height: size
    radius: Math.round(size / 4)
    color: Qt.rgba(Kirigami.Theme.highlightColor.r, Kirigami.Theme.highlightColor.g, Kirigami.Theme.highlightColor.b, 0.12)
    readonly property bool isFile: source.indexOf("/") === 0 || source.indexOf("https://") === 0
    Image {
        id: pic
        anchors.fill: parent; anchors.margins: Math.round(box.size * 0.12)
        visible: box.isFile && status === Image.Ready
        source: !box.isFile ? "" : box.source.indexOf("/") === 0 ? "file://" + box.source : box.source
        sourceSize.width: box.size * 2; sourceSize.height: box.size * 2
        fillMode: Image.PreserveAspectFit
        asynchronous: true
    }
    Kirigami.Icon {
        id: themed
        anchors.fill: parent; anchors.margins: Math.round(box.size * 0.14)
        visible: !box.isFile && box.source !== "" && valid
        source: box.isFile ? "" : box.source
        fallback: ""
    }
    Text {
        anchors.centerIn: parent
        visible: !(box.isFile && pic.status === Image.Ready) && !(themed.visible)
        text: (box.name || "?").charAt(0).toUpperCase()
        color: Kirigami.Theme.highlightColor
        font.pixelSize: Math.round(box.size * 0.45); font.weight: Font.DemiBold
    }
}
