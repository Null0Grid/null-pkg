/*
    Minimal: the Null mark and a thin bar. No effects, quickest to draw.
    SPDX-License-Identifier: GPL-3.0-only
*/
import QtQuick
import org.kde.kirigami as Kirigami
import "../Look.js" as Look

Rectangle {
    id: root
    color: Look.backdrop
    property int stage: 0
    readonly property real u: height / 1080
    readonly property bool still: Kirigami.Units.longDuration <= 1
    Progress { id: prog; stage: root.stage; still: root.still }

    Column {
        anchors.centerIn: parent
        spacing: 56 * root.u
        opacity: prog.closing ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: root.still ? 0 : 400 } }
        Image {
            anchors.horizontalCenter: parent.horizontalCenter
            source: "../images/mark.png"
            width: 200 * root.u; height: width
            fillMode: Image.PreserveAspectFit; smooth: true
        }
        Rectangle {   // the bar
            anchors.horizontalCenter: parent.horizontalCenter
            width: 360 * root.u; height: 4 * root.u; radius: height / 2
            color: Qt.rgba(0.5, 0.55, 0.65, 0.25)
            Rectangle { width: parent.width * prog.value; height: parent.height; radius: parent.radius; color: Look.bar }
        }
    }
}
