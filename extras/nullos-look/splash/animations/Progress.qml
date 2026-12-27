// The loading progress every animation shares: ksplashqml sets stage 1 and 2 at once, then
// one more for each part of Plasma that reports in, and quits at 6 (the desktop is ready).
// value runs 0..1: it jumps to each step's mark, then creeps on while the step takes its
// time, but never claims the next one.
import QtQuick

QtObject {
    id: p
    property int stage: 0
    property bool still: false
    property real value: 0
    readonly property var marks: [0, 0.06, 0.12, 0.38, 0.62, 0.84, 1]
    readonly property var notes: ["", "starting session", "starting session", "loading settings",
                                  "opening desktop", "opening desktop", ""]
    readonly property string note: notes[Math.max(0, Math.min(stage, 6))]
    readonly property bool closing: stage >= 5

    onStageChanged: {
        const s = Math.max(0, Math.min(stage, 6));
        const here = marks[s], next = marks[Math.min(s + 1, 6)];
        run.stop();
        jump.to = Math.max(value, here);
        creep.to = Math.max(jump.to, here + (next - here) * 0.8);
        run.start();
    }
    property SequentialAnimation run: SequentialAnimation {
        NumberAnimation { id: jump; target: p; property: "value"; duration: p.still ? 0 : 420; easing.type: Easing.OutCubic }
        NumberAnimation { id: creep; target: p; property: "value"; duration: 9000; easing.type: Easing.OutQuad }
    }
}
