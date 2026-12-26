// a mini screen with the bar drawn on one wall, floating or full length
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Item {
    property string edge: "bottom"
    property string style: "float"
    anchors.fill: parent
    readonly property bool side: edge !== "bottom"
    readonly property real t: Math.max(6, Math.min(width, height) * 0.11)   // bar thickness
    readonly property real m: style === "float" ? t * 0.6 : 0                // floating gap
    Rectangle {
        color: Kirigami.Theme.highlightColor
        radius: parent.style === "float" ? parent.t / 2 : 0
        width: parent.side ? parent.t : (parent.style === "full" ? parent.width : parent.width * 0.55)
        height: parent.side ? (parent.style === "full" ? parent.height : parent.height * 0.6) : parent.t
        x: parent.edge === "left" ? parent.m : parent.edge === "right" ? parent.width - width - parent.m : (parent.width - width) / 2
        y: parent.side ? (parent.height - height) / 2 : parent.height - height - parent.m
        // the icons, in the middle of the bar either way
        Row {
            visible: !parent.parent.side; anchors.centerIn: parent; spacing: 3
            Repeater { model: 5; Rectangle { width: 4; height: 4; radius: 1; color: Kirigami.Theme.highlightedTextColor } }
        }
        Column {
            visible: parent.parent.side; anchors.centerIn: parent; spacing: 3
            Repeater { model: 5; Rectangle { width: 4; height: 4; radius: 1; color: Kirigami.Theme.highlightedTextColor } }
        }
    }
}
