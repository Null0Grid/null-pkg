// Turns Plasma's startup steps (ksplashqml's stage, 1 to 6) into a steady 0 to 1
import QtQuick
import org.kde.kirigami as Kirigami
Item {
    id: steps
    property int stage: 0
    property real progress: 0
    readonly property bool still: Kirigami.Units.longDuration <= 1   // animations are off
    readonly property bool closing: stage >= 5                       // the desktop is next
    readonly property var marks: [0, 0.06, 0.12, 0.38, 0.62, 0.9, 1]
    readonly property string note: ["", "starting session", "starting session", "loading settings", "opening desktop", "opening desktop", ""][Math.max(0, Math.min(stage, 6))]
    readonly property string label: note.charAt(0).toUpperCase() + note.slice(1)
    onStageChanged: {
        const s = Math.max(0, Math.min(stage, 6)), here = marks[s], next = marks[Math.min(s + 1, 6)];
        run.stop();
        jump.to = Math.max(progress, here);
        creep.to = Math.max(jump.to, here + (next - here) * 0.8);   // never claims the next step
        run.start();
    }
    SequentialAnimation {
        id: run
        NumberAnimation { id: jump; target: steps; property: "progress"; duration: steps.still ? 0 : 420; easing.type: Easing.OutCubic }
        NumberAnimation { id: creep; target: steps; property: "progress"; duration: 9000; easing.type: Easing.OutQuad }
    }
}
