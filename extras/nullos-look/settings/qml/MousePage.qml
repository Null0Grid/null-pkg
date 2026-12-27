// Mouse & Touchpad: one card per device, changed live through KWin (which saves each change
// to ~/.config/kcminputrc for that device). Double-click speed is shared, in kdeglobals.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "Kcfg.js" as Kcfg

SettingsPage {
    id: pg
    title: "Mouse & Touchpad"
    property var devices: []
    property int dclick: 400
    readonly property var dclicks: [200, 300, 400, 500, 700, 900]
    readonly property var scrolls: [0.5, 1, 1.5, 2, 3]

    function refresh() {
        devices = nullos.inputDevices().filter(function (d) { return d.pointer && d.enabled !== undefined })
        dclick = parseInt(Kcfg.get(nullos, "kdeglobals", ["KDE"], "DoubleClickInterval", 400)) || 400
        note = devices.length ? "" : "No mouse or touchpad found. This page needs the Plasma (Wayland) session."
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

    Repeater {
        model: pg.devices
        delegate: Section {
            id: card
            required property var modelData
            readonly property var d: modelData
            title: (d.touchpad ? "Touchpad · " : "Mouse · ") + d.name
            Row2 {
                label: "Use this device"
                sub: d.touchpad ? "Turn off to use only a mouse" : ""
                QQC2.Switch { checked: card.d.enabled; onToggled: pg.set(card.d, "enabled", checked) }
            }
            Row2 {
                label: "Pointer speed"
                visible: !!card.d.supportsPointerAcceleration
                enabled: card.d.enabled
                QQC2.Label { text: "Slow"; opacity: 0.6 }
                QQC2.Slider {
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 10
                    from: -1; to: 1; stepSize: 0.1
                    value: card.d.pointerAcceleration
                    onPressedChanged: if (!pressed) pg.set(card.d, "pointerAcceleration", Math.round(value * 10) / 10)
                }
                QQC2.Label { text: "Fast"; opacity: 0.6 }
            }
            Row2 {
                label: "Pointer acceleration"
                sub: "Moving faster sends the pointer further. Off: the same distance at any speed"
                visible: !!card.d.supportsPointerAccelerationProfileFlat
                enabled: card.d.enabled
                QQC2.Switch {
                    checked: !card.d.pointerAccelerationProfileFlat
                    onToggled: pg.set(card.d, checked ? "pointerAccelerationProfileAdaptive" : "pointerAccelerationProfileFlat", true)
                }
            }
            Row2 {
                label: "Left-handed"
                sub: "Swap the left and right buttons"
                visible: !!card.d.supportsLeftHanded
                enabled: card.d.enabled
                QQC2.Switch { checked: card.d.leftHanded; onToggled: pg.set(card.d, "leftHanded", checked) }
            }
            Row2 {
                label: "Natural scrolling"
                sub: "Content moves the way your fingers do, like on a phone"
                visible: !!card.d.supportsNaturalScroll
                enabled: card.d.enabled
                QQC2.Switch { checked: card.d.naturalScroll; onToggled: pg.set(card.d, "naturalScroll", checked) }
            }
            Row2 {
                label: "Scroll speed"
                enabled: card.d.enabled
                QQC2.ComboBox {
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 10
                    model: pg.scrolls.map(function (f) { return f === 1 ? "Normal" : f + "×" })
                    currentIndex: Math.max(0, pg.scrolls.indexOf(Math.round((card.d.scrollFactor || 1) * 10) / 10))
                    onActivated: function (i) { pg.set(card.d, "scrollFactor", pg.scrolls[i]) }
                }
            }
            Row2 {
                label: "Tap to click"
                sub: "One finger taps to click, two to right-click"
                visible: !!card.d.touchpad && card.d.tapFingerCount > 0
                enabled: card.d.enabled
                QQC2.Switch { checked: card.d.tapToClick; onToggled: pg.set(card.d, "tapToClick", checked) }
            }
            Row2 {
                label: "Turn off while typing"
                sub: "So your palm doesn't move the pointer"
                visible: !!card.d.supportsDisableWhileTyping
                enabled: card.d.enabled
                QQC2.Switch { checked: card.d.disableWhileTyping; onToggled: pg.set(card.d, "disableWhileTyping", checked) }
            }
            Row2 {
                label: "Scroll with two fingers"
                sub: "Off: scroll along the touchpad's edge"
                visible: !!card.d.supportsScrollTwoFinger && !!card.d.supportsScrollEdge
                enabled: card.d.enabled
                QQC2.Switch { checked: card.d.scrollTwoFinger; onToggled: pg.set(card.d, checked ? "scrollTwoFinger" : "scrollEdge", true) }
            }
            Row2 {
                label: "Middle-click by pressing left and right together"
                visible: !!card.d.supportsMiddleEmulation
                enabled: card.d.enabled
                QQC2.Switch { checked: card.d.middleEmulation; onToggled: pg.set(card.d, "middleEmulation", checked) }
            }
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
