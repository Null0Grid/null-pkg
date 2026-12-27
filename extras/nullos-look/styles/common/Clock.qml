import QtQuick
Column {
    id: clock
    property var look
    property string family: "Null Mono"
    property date now: new Date()
    readonly property string time: Qt.formatTime(now, "HH:mm")
    Timer { interval: 1000; running: true; repeat: true; onTriggered: clock.now = new Date() }
    Text { text: clock.time; color: clock.look.ink; font.family: clock.family; font.pixelSize: 72 }
    Text { text: Qt.formatDate(clock.now, "dddd, d MMMM"); color: clock.look.quiet; font.family: clock.family; font.pixelSize: 24 }
}
