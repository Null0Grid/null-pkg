/*
    Pulse: the Null mark breathes in the middle of a ring that fills as Plasma loads.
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
    Progress { id: prog; stage: root.stage; still: root.still; onValueChanged: ring.requestPaint() }

    Item {
        id: middle
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -40 * root.u
        width: 420 * root.u; height: width
        opacity: prog.closing ? 0 : 1
        scale: prog.closing ? 1.15 : 1
        Behavior on opacity { NumberAnimation { duration: root.still ? 0 : 700 } }
        Behavior on scale { NumberAnimation { duration: root.still ? 0 : 700; easing.type: Easing.InQuad } }

        Canvas {   // the ring: a faint track and the filled part, with a soft glow
            id: ring
            anchors.fill: parent
            onPaint: {
                const c = getContext("2d"), r = width / 2 - 14 * root.u, a0 = -Math.PI / 2
                c.reset()
                c.lineCap = "round"
                c.lineWidth = 6 * root.u
                c.strokeStyle = Qt.rgba(0.5, 0.55, 0.65, 0.22)
                c.beginPath(); c.arc(width / 2, height / 2, r, 0, 2 * Math.PI); c.stroke()
                if (prog.value <= 0) return
                if (Look.glow) {
                    c.shadowColor = Look.bar
                    c.shadowBlur = 18 * root.u
                }
                c.strokeStyle = Look.bar
                c.beginPath(); c.arc(width / 2, height / 2, r, a0, a0 + 2 * Math.PI * prog.value); c.stroke()
            }
        }
        Image {
            source: "../images/mark.png"
            anchors.centerIn: parent
            width: parent.width * 0.56; height: width
            fillMode: Image.PreserveAspectFit
            smooth: true
            SequentialAnimation on scale {
                running: !root.still; loops: Animation.Infinite
                NumberAnimation { from: 0.95; to: 1.04; duration: 1100; easing.type: Easing.InOutSine }
                NumberAnimation { from: 1.04; to: 0.95; duration: 1100; easing.type: Easing.InOutSine }
            }
            SequentialAnimation on opacity {
                running: !root.still; loops: Animation.Infinite
                NumberAnimation { from: 0.75; to: 1; duration: 1100; easing.type: Easing.InOutSine }
                NumberAnimation { from: 1; to: 0.75; duration: 1100; easing.type: Easing.InOutSine }
            }
        }
    }
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: middle.bottom
        anchors.topMargin: 48 * root.u
        spacing: 14 * root.u
        opacity: prog.closing ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: root.still ? 0 : 500 } }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "NULLOS"; color: Look.ink
            font.family: "Silkscreen"; font.pixelSize: 56 * root.u; font.letterSpacing: 10 * root.u
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: prog.note || " "; color: Look.quiet
            font.family: "Null Mono"; font.pixelSize: 22 * root.u
        }
    }
}
