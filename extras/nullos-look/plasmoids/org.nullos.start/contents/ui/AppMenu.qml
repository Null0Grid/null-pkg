// What right-clicking an app offers, in every look: pin it in the start menu, put it on the
// desktop (a launcher in your Desktop folder), or pin it to the taskbar.
import QtQuick
import QtQuick.Controls as QQC2

QQC2.Menu {
    id: m
    required property var k
    property var source: null
    property int row: -1
    property string fid: ""
    function show(source, row, fid) { m.source = source; m.row = row; m.fid = fid || ""; popup(); }
    QQC2.MenuItem {
        text: m.fid !== "" && m.k.favorites.isFavorite(m.fid) ? "Unpin from Start" : "Pin to Start"
        icon.name: "pin"
        enabled: m.fid !== ""
        onTriggered: m.k.togglePin(m.fid)
    }
    QQC2.MenuItem { text: "Add to desktop"; icon.name: "list-add"; onTriggered: m.k.addLauncher(m.source, m.row, "addToDesktop") }
    QQC2.MenuItem { text: "Pin to taskbar"; icon.name: "pin"; onTriggered: m.k.addLauncher(m.source, m.row, "addToTaskManager") }
}
