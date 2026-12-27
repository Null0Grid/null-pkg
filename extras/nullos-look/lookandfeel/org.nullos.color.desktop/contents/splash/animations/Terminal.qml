/*
    Terminal: the boot log types itself under the nullos prompt, one line per step,
    with a progress bar drawn in characters.
    SPDX-License-Identifier: GPL-3.0-only
*/
import QtQuick
import org.kde.kirigami as Kirigami
import "../Look.js" as Look

Rectangle {
    id: root
    color: Look.backdrop
    property int stage: 0
    readonly property real u: height / 1080          // sizes are designed at 1080p
    readonly property bool still: Kirigami.Units.longDuration <= 1
    Progress { id: prog; stage: root.stage; still: root.still }

    // the command types itself first, then a log line appears for each step
    readonly property string command: "startplasma-wayland"
    property int typed: still ? command.length : 0
    NumberAnimation on typed { from: 0; to: root.command.length; duration: root.still ? 0 : 700 }
    readonly property var log: [
        { at: 1, text: "session bus up" },
        { at: 2, text: "kwin started (wayland)" },
        { at: 3, text: "settings loaded" },
        { at: 4, text: "plasmashell started" },
        { at: 5, text: "desktop ready" }
    ]
    readonly property int cells: 24
    readonly property int filled: Math.round(prog.value * cells)

    Column {
        anchors.centerIn: parent
        width: Math.min(parent.width * 0.8, 1100 * root.u)
        spacing: 10 * root.u
        opacity: prog.closing ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: root.still ? 0 : 700; easing.type: Easing.InQuad } }

        Image {   // the Null mark, small, above the prompt
            source: "../images/mark.png"
            width: 110 * root.u; height: width
            fillMode: Image.PreserveAspectFit
            smooth: true
        }
        Item { width: 1; height: 16 * root.u }
        Text {
            textFormat: Text.StyledText
            text: "<font color='" + Look.bar + "'>┌──(</font><font color='" + Look.splitB + "'>nullos</font><font color='" + Look.bar + "'>)-[</font>~<font color='" + Look.bar + "'>]</font>"
            color: Look.ink
            font.family: "Null Mono"; font.pixelSize: 28 * root.u
        }
        Text {
            textFormat: Text.StyledText
            text: "<font color='" + Look.bar + "'>└─</font><font color='" + Look.splitB + "'>$</font> " + root.command.slice(0, root.typed)
                  + (root.typed < root.command.length || cursor.on ? "<font color='" + Look.ink + "'>█</font>" : "")
            color: Look.ink
            font.family: "Null Mono"; font.pixelSize: 28 * root.u
        }
        Repeater {
            model: root.log
            Text {
                required property var modelData
                visible: root.stage >= modelData.at && root.typed >= root.command.length
                textFormat: Text.StyledText
                text: "[ <font color='" + Look.bar + "'>OK</font> ] " + modelData.text
                color: Look.quiet
                font.family: "Null Mono"; font.pixelSize: 24 * root.u
                opacity: visible ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: root.still ? 0 : 200 } }
            }
        }
        Item { width: 1; height: 12 * root.u }
        Text {   // [██████··········]  42%
            textFormat: Text.StyledText
            text: "<font color='" + Look.quiet + "'>[</font><font color='" + Look.bar + "'>" + "█".repeat(root.filled) + "</font><font color='" + Look.quiet + "'>"
                  + "·".repeat(root.cells - root.filled) + "]</font>  " + String(Math.round(prog.value * 100)).padStart(3, " ") + "%"
            color: Look.ink
            font.family: "Null Mono"; font.pixelSize: 24 * root.u
        }
    }
    Timer { id: cursor; property bool on: true; interval: 530; repeat: true; running: !root.still; onTriggered: on = !on }
}
