/*
    Horizon: the first nullos loading animation (Splash.qml loads the one you chose).
    SPDX-License-Identifier: GPL-3.0-only

    The horizon line is the loading bar: it draws outwards from the middle as Plasma reports
    its startup steps. At the last step the picture becomes the mode's Horizon wallpaper, so
    the desktop opens on the same image.

    One file for all three modes: colors come from ../Look.js, pictures from ../images/.
    make-splash.py copies splash/ into each mode's Global Theme; edit it there, not in lookandfeel/.
*/
import QtQuick
import org.kde.kirigami as Kirigami
import "../Look.js" as Look

Rectangle {
    id: root
    color: Look.backdrop

    // Set by ksplashqml: 1 and 2 at once, then one more for each part of Plasma that
    // reports in. It quits at 6, when the desktop is ready, so 5 is the last one drawn.
    property int stage: 0
    readonly property bool still: Kirigami.Units.longDuration <= 1   // animations are off

    readonly property var marks: [0, 0.06, 0.12, 0.38, 0.62, 0.84, 1]
    readonly property var notes: ["", "starting session", "starting session", "loading settings",
                                  "opening desktop", "opening desktop", ""]
    property real progress: 0
    property bool closing: stage >= 5

    onStageChanged: {
        const s = Math.max(0, Math.min(stage, 6));
        const here = marks[s], next = marks[Math.min(s + 1, 6)];
        advance.stop();
        jump.to = Math.max(progress, here);
        // keep moving while a step takes its time, but never claim the next one
        creep.to = Math.max(jump.to, here + (next - here) * 0.8);
        advance.start();
        if (s > 2)
            glitch.kick(3);
    }

    SequentialAnimation {
        id: advance
        NumberAnimation { id: jump; target: root; property: "progress"; duration: root.still ? 0 : 420; easing.type: Easing.OutCubic }
        NumberAnimation { id: creep; target: root; property: "progress"; duration: 9000; easing.type: Easing.OutQuad }
    }

    // A few ticks of displaced slices and split colors: when the mark lands, and shortly
    // again at each step. Offsets are whole pixels of the picture; 0 is at rest.
    Timer {
        id: glitch
        property int left: 0
        property var shift: [0, 0, 0, 0, 0, 0]
        property real split: 0
        function kick(ticks) { if (!root.still) { left = Math.max(left, ticks); start(); } }
        interval: 50
        repeat: true
        onTriggered: {
            left--;
            if (left <= 0) {
                shift = [0, 0, 0, 0, 0, 0];
                split = 0;
                stop();
                return;
            }
            const reach = Math.min(1, left / 8) * 46 + 8;
            shift = shift.map(() => Math.random() < 0.5 ? 0 : Math.round((Math.random() * 2 - 1) * reach));
            split = Math.round(4 + Math.random() * reach * 0.3);
        }
    }
    Component.onCompleted: glitch.kick(14)

    // The picture is 1920 x 1080 and covers the screen the way Plasma places a wallpaper
    Item {
        id: art
        width: 1920
        height: 1080
        anchors.centerIn: parent
        scale: Math.max(root.width / width, root.height / height)

        readonly property real horizon: 669.5
        // half the width of the picture that is actually on screen
        readonly property real reach: Math.min(width, root.width / scale) / 2

        Image { source: "../images/back.jpg"; anchors.fill: parent }

        // Color and White: the sun comes up behind the horizon as the bar fills
        Item {
            visible: Look.sun
            width: parent.width
            height: art.horizon
            clip: true
            Image {
                source: Look.sun ? "../images/sun.png" : ""
                x: Look.sunX
                y: Look.sunY + (1 - Math.min(1, root.progress / 0.84)) * (art.horizon - Look.sunY)
            }
        }

        // The finished picture, with its floor and reflection
        Image {
            source: "../images/scene.jpg"
            anchors.fill: parent
            opacity: root.closing ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: root.still ? 0 : 900; easing.type: Easing.InOutQuad } }
        }

        // The Null mark, in six slices so it can tear
        Item {
            id: mark
            z: 1   // in front of the horizon, as on the wallpapers
            x: Look.markX
            y: Look.markY
            width: Look.markW
            height: Look.markH
            opacity: 0
            NumberAnimation on opacity { from: 0; to: 1; duration: root.still ? 0 : 160 }
            // once the finished picture is in, its own mark takes over from this one
            SequentialAnimation {
                running: root.closing
                PauseAnimation { duration: root.still ? 0 : 900 }
                NumberAnimation { target: mark; property: "opacity"; to: 0; duration: root.still ? 0 : 250 }
            }

            Repeater {
                model: 6
                Item {
                    id: slice
                    required property int index
                    readonly property real h: mark.height / 6
                    y: index * h
                    width: mark.width
                    height: h
                    Item {   // clipped wide, so a displaced slice is not cut off
                        x: -100
                        width: mark.width + 200
                        height: parent.height
                        clip: true
                        Image { source: "../images/mark-a.png"; visible: glitch.split > 0; x: 100 + glitch.shift[slice.index] - glitch.split; y: -slice.y }
                        Image { source: "../images/mark-b.png"; visible: glitch.split > 0; x: 100 + glitch.shift[slice.index] + glitch.split; y: -slice.y }
                        Image { source: "../images/mark.png"; x: 100 + glitch.shift[slice.index]; y: -slice.y }
                    }
                }
            }
        }

        // The horizon: loading bar
        Item {
            id: bar
            readonly property real half: art.reach * root.progress
            x: art.width / 2 - half
            y: art.horizon
            width: half * 2
            Rectangle {   // soft light above and below the line
                visible: Look.glow
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width
                height: 28
                y: -14
                opacity: 0.35
                gradient: Gradient {
                    GradientStop { position: 0; color: "transparent" }
                    GradientStop { position: 0.5; color: Look.bar }
                    GradientStop { position: 1; color: "transparent" }
                }
            }
            Rectangle { width: parent.width; height: Look.barHeight; y: -height / 2; color: Look.bar }
            // the two ends that are still travelling
            Rectangle { width: 18; height: Look.barHeight + 4; y: -height / 2; x: 0; color: Look.head }
            Rectangle { width: 18; height: Look.barHeight + 4; y: -height / 2; x: parent.width - width; color: Look.head }
        }

        // Name and current step
        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            y: Look.textY
            opacity: root.closing ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: root.still ? 0 : 500 } }

            Repeater {
                model: [ { c: Look.splitA, d: -1 }, { c: Look.splitB, d: 1 }, { c: Look.ink, d: 0 } ]
                Text {
                    required property var modelData
                    visible: modelData.d === 0 || glitch.split > 0
                    x: -width / 2 + modelData.d * glitch.split * 0.6 + 6
                    text: "NULLOS"
                    textFormat: Text.PlainText
                    color: modelData.c
                    font.family: "Silkscreen"
                    font.pixelSize: 64
                    font.letterSpacing: 12
                }
            }
            Text {
                x: -width / 2
                y: 92
                text: root.notes[Math.max(0, Math.min(root.stage, 6))]
                textFormat: Text.PlainText
                color: Look.quiet
                font.family: "Null Mono"
                font.pixelSize: 24
                Accessible.name: text
                Accessible.role: Accessible.StaticText
            }
        }
    }
}
