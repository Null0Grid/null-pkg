/*
    Scan: a glowing scanline sweeps down the screen and draws the Null mark behind it,
    like an old CRT warming up. The line's height is the loading progress.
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

    Image {   // the mode's sky, dim, under everything
        anchors.fill: parent
        source: "../images/back.jpg"
        fillMode: Image.PreserveAspectCrop
        opacity: 0.35
    }

    Item {
        id: art
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -30 * root.u
        width: 520 * root.u; height: width
        opacity: prog.closing ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: root.still ? 0 : 700 } }
        readonly property real edge: height * prog.value     // where the scanline is

        Image {   // what's not drawn yet: a faint ghost
            anchors.fill: parent; source: "../images/mark.png"
            fillMode: Image.PreserveAspectFit; opacity: 0.08; smooth: true
        }
        Item {   // what's drawn: the mark down to the line
            width: parent.width; height: art.edge; clip: true
            Image { width: art.width; height: art.height; source: "../images/mark.png"; fillMode: Image.PreserveAspectFit; smooth: true }
        }
        Rectangle {   // the scanline, a bit wider than the mark
            visible: prog.value > 0 && prog.value < 1
            x: -parent.width * 0.15; width: parent.width * 1.3
            y: art.edge - height / 2; height: 3 * root.u
            color: Look.bar
            Rectangle {
                visible: Look.glow
                anchors.centerIn: parent
                width: parent.width; height: 40 * root.u
                opacity: 0.35
                gradient: Gradient {
                    GradientStop { position: 0; color: "transparent" }
                    GradientStop { position: 0.5; color: Look.bar }
                    GradientStop { position: 1; color: "transparent" }
                }
            }
        }
    }

    Canvas {   // fine CRT lines over the whole screen, drawn once
        anchors.fill: parent
        opacity: 0.07
        onPaint: {
            const c = getContext("2d"), step = Math.max(2, Math.round(4 * root.u))
            c.reset(); c.fillStyle = "#000000"
            for (let y = 0; y < height; y += step) c.fillRect(0, y, width, 1)
        }
    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: art.bottom
        anchors.topMargin: 56 * root.u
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
            text: (prog.note || " ") + (prog.note ? "  " + Math.round(prog.value * 100) + "%" : "")
            color: Look.quiet
            font.family: "Null Mono"; font.pixelSize: 22 * root.u
        }
    }
}
