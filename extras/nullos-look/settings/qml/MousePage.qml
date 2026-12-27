// Mouse & Touchpad: the main mouse, adding one, and the selected one's options (DevicePicker).
// Its options change live through KWin, which saves each change to ~/.config/kcminputrc. Double-click speed is shared, in kdeglobals.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "Kcfg.js" as Kcfg

SettingsPage {
    id: pg
    title: "Mouse & Touchpad"
    property var devices: []
    // the KWin device behind the mouse picked in the green box (KWin names devices eventN)
    readonly property var sel: {
        if (!mice.selected) return null
        for (var i = 0; i < devices.length; i++) if (mice.selected.events.indexOf(devices[i].sysName) >= 0) return devices[i]
        return null
    }
    readonly property var s: sel || ({})
    property int dclick: 400
    readonly property var dclicks: [200, 300, 400, 500, 700, 900]
    readonly property var scrolls: [0.5, 1, 1.5, 2, 3]

    function refresh() {
        devices = nullos.inputDevices().filter(function (d) { return d.pointer && d.enabled !== undefined })
        dclick = parseInt(Kcfg.get(nullos, "kdeglobals", ["KDE"], "DoubleClickInterval", 400)) || 400
    }
    function set(d, prop, value) {
        if (!nullos.inputSet(d.sysName, prop, value)) message = "Couldn't change " + d.name
        refresh()
    }
    function dlabel(ms) { return ms <= 200 ? "Very fast" : ms <= 300 ? "Fast" : ms <= 400 ? "Normal" : ms <= 500 ? "Slow" : ms <= 700 ? "Slower" : "Very slow" }
    Component.onCompleted: refresh()
    Connections {
        target: nullos
        function onDone(tag, code, out) { if (tag === "dclick") { if (code !== 0) pg.message = out; pg.refresh() } }
    }

    DevicePicker {
        id: mice
        kind: "pointer"
        page: pg
        QQC2.Label {
            visible: !pg.sel
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: mice.selected && mice.selected.why === "away" ? "Not plugged in." : "Speed and scrolling settings show up in the Plasma (Wayland) session."
        }
        Row2 {
            label: "Pointer speed"
            visible: !!pg.s.supportsPointerAcceleration
            enabled: !!pg.s.enabled
            QQC2.Label { text: "Slow"; opacity: 0.6 }
            QQC2.Slider {
                Layout.preferredWidth: Kirigami.Units.gridUnit * 10
                from: -1; to: 1; stepSize: 0.1
                value: pg.s.pointerAcceleration || 0
                onPressedChanged: if (!pressed) pg.set(pg.sel, "pointerAcceleration", Math.round(value * 10) / 10)
            }
            QQC2.Label { text: "Fast"; opacity: 0.6 }
        }
        Row2 {
            label: "Pointer acceleration"
            sub: "Moving faster sends the pointer further. Off: the same distance at any speed"
            visible: !!pg.s.supportsPointerAccelerationProfileFlat
            enabled: !!pg.s.enabled
            QQC2.Switch {
                checked: !pg.s.pointerAccelerationProfileFlat
                onToggled: pg.set(pg.sel, checked ? "pointerAccelerationProfileAdaptive" : "pointerAccelerationProfileFlat", true)
            }
        }
        Row2 {
            label: "Left-handed"
            sub: "Swap the left and right buttons"
            visible: !!pg.s.supportsLeftHanded
            enabled: !!pg.s.enabled
            QQC2.Switch { checked: !!pg.s.leftHanded; onToggled: pg.set(pg.sel, "leftHanded", checked) }
        }
        Row2 {
            label: "Natural scrolling"
            sub: "Content moves the way your fingers do, like on a phone"
            visible: !!pg.s.supportsNaturalScroll
            enabled: !!pg.s.enabled
            QQC2.Switch { checked: !!pg.s.naturalScroll; onToggled: pg.set(pg.sel, "naturalScroll", checked) }
        }
        Row2 {
            label: "Scroll speed"
            visible: !!pg.sel
            enabled: !!pg.s.enabled
            QQC2.ComboBox {
                Layout.preferredWidth: Kirigami.Units.gridUnit * 10
                model: pg.scrolls.map(function (f) { return f === 1 ? "Normal" : f + "×" })
                currentIndex: Math.max(0, pg.scrolls.indexOf(Math.round((pg.s.scrollFactor || 1) * 10) / 10))
                onActivated: function (i) { pg.set(pg.sel, "scrollFactor", pg.scrolls[i]) }
            }
        }
        Row2 {
            label: "Tap to click"
            sub: "One finger taps to click, two to right-click"
            visible: !!pg.s.touchpad && pg.s.tapFingerCount > 0
            enabled: !!pg.s.enabled
            QQC2.Switch { checked: !!pg.s.tapToClick; onToggled: pg.set(pg.sel, "tapToClick", checked) }
        }
        Row2 {
            label: "Turn off while typing"
            sub: "So your palm doesn't move the pointer"
            visible: !!pg.s.supportsDisableWhileTyping
            enabled: !!pg.s.enabled
            QQC2.Switch { checked: !!pg.s.disableWhileTyping; onToggled: pg.set(pg.sel, "disableWhileTyping", checked) }
        }
        Row2 {
            label: "Scroll with two fingers"
            sub: "Off: scroll along the touchpad's edge"
            visible: !!pg.s.supportsScrollTwoFinger && !!pg.s.supportsScrollEdge
            enabled: !!pg.s.enabled
            QQC2.Switch { checked: !!pg.s.scrollTwoFinger; onToggled: pg.set(pg.sel, checked ? "scrollTwoFinger" : "scrollEdge", true) }
        }
        Row2 {
            label: "Middle-click by pressing left and right together"
            visible: !!pg.s.supportsMiddleEmulation
            enabled: !!pg.s.enabled
            QQC2.Switch { checked: !!pg.s.middleEmulation; onToggled: pg.set(pg.sel, "middleEmulation", checked) }
        }
    }

    Section {
        title: "Every device"
        Row2 {
            label: "Double-click speed"
            sub: "How quickly two clicks count as a double-click"
            QQC2.ComboBox {
                Layout.preferredWidth: Kirigami.Units.gridUnit * 10
                model: pg.dclicks.map(pg.dlabel)
                currentIndex: Math.max(0, pg.dclicks.indexOf(pg.dclick))
                onActivated: function (i) { nullos.start("dclick", "kwriteconfig6", Kcfg.set("kdeglobals", ["KDE"], "DoubleClickInterval", pg.dclicks[i], true)) }
            }
        }
    }
}
