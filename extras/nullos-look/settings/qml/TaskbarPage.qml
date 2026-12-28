// Taskbar: the start menu, which wall, floating or full, and how it hides (null-bar).
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

SettingsPage {
    title: "Taskbar"
    message: nullos.error
    note: nullos.busy ? "Changing the bar…" : "Moving the bar, or switching to or from KDE's menu, rebuilds it and restarts the desktop for a moment."
    Section {
        title: "Arrange"
        Row2 {
            label: "Rearrange the bar"
            sub: "Drag anything on the bar where you want it, then press Done"
            QQC2.Button { text: "Rearrange"; icon.name: "transform-move"; enabled: !nullos.busy; onClicked: nullos.start("bar-edit", "null-bar", ["edit"]) }
        }
        Row2 {
            label: "Back to nullos's order"
            sub: "The original order and pinned apps"
            QQC2.Button { text: "Reset"; enabled: !nullos.busy; onClicked: resetBar.open() }
        }
    }
    QQC2.Dialog {
        id: resetBar
        parent: QQC2.Overlay.overlay
        x: parent ? Math.round((parent.width - width) / 2) : 0
        y: parent ? Math.round((parent.height - height) / 3) : 0
        modal: true
        title: "Reset the bar?"
        contentHeight: resetText.implicitHeight
        QQC2.Label { id: resetText; text: "Your order and pinned apps go back to nullos's own. The desktop restarts for a moment." }
        footer: QQC2.DialogButtonBox {
            QQC2.Button { text: "Cancel"; QQC2.DialogButtonBox.buttonRole: QQC2.DialogButtonBox.RejectRole }
            QQC2.Button { text: "Reset the bar"; QQC2.DialogButtonBox.buttonRole: QQC2.DialogButtonBox.AcceptRole }
        }
        onAccepted: nullos.start("bar-edit", "null-bar", ["reset"])
    }
    Section {
        title: "Start menu"
        GridLayout {
            columns: 3
            columnSpacing: Kirigami.Units.largeSpacing
            rowSpacing: Kirigami.Units.largeSpacing
            Layout.fillWidth: true
            Repeater {
                model: [ { id: "terminal", name: "Terminal", blurb: "A prompt to type into; Alt + a letter opens a pinned app" },
                         { id: "grid",     name: "Grid",     blurb: "Pinned apps as tiles, recent files, power at the bottom" },
                         { id: "rail",     name: "Rail",     blurb: "A slim rail beside every app, A to Z" },
                         { id: "hud",      name: "HUD",      blurb: "Covers the screen: apps on a ring, power at the top" },
                         { id: "kickoff",  name: "KDE menu", blurb: "Plasma's own start menu (Kickoff), as before" } ]
                delegate: Choice {
                    required property var modelData
                    name: modelData.name
                    blurb: modelData.blurb
                    current: nullos.barStart === modelData.id
                    onClicked: nullos.setBarStart(modelData.id)
                    Image {
                        anchors.fill: parent
                        source: "file:///usr/share/nullos/start-previews/" + modelData.id + ".png"
                        fillMode: Image.PreserveAspectCrop
                        smooth: true
                        asynchronous: true
                    }
                }
            }
        }
        QQC2.Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: "In every nullos look, right-click an app to pin it to Start, add it to the desktop or pin it to the taskbar. The Meta key opens the start menu."
        }
    }
    Section {
        title: "Wall"
        RowLayout {
            spacing: Kirigami.Units.largeSpacing
            Repeater {
                model: [ { id: "left", name: "Left" }, { id: "bottom", name: "Bottom" }, { id: "right", name: "Right" } ]
                delegate: Choice {
                    required property var modelData
                    name: modelData.name
                    current: nullos.barEdge === modelData.id
                    onClicked: nullos.placeBar(modelData.id, nullos.barStyle)
                    BarSketch { edge: modelData.id; style: nullos.barStyle }
                }
            }
        }
    }
    Section {
        title: "Style"
        RowLayout {
            spacing: Kirigami.Units.largeSpacing
            Choice {
                name: "Floating"; blurb: "A rounded bar in the middle of the wall"
                current: nullos.barStyle === "float"
                onClicked: nullos.placeBar(nullos.barEdge, "float")
                BarSketch { edge: nullos.barEdge; style: "float" }
            }
            Choice {
                name: "Full"; blurb: "The whole wall, icons still in the middle"
                current: nullos.barStyle === "full"
                onClicked: nullos.placeBar(nullos.barEdge, "full")
                BarSketch { edge: nullos.barEdge; style: "full" }
            }
            Item { Layout.fillWidth: true; Layout.preferredWidth: 1 }
        }
    }
    Section {
        title: "Hiding"
        QQC2.ButtonGroup { id: hideGroup }
        Repeater {
            model: [ { id: "dodge",    name: "Slide away when a window covers it" },
                     { id: "autohide", name: "Hide until the pointer reaches the edge" },
                     { id: "always",   name: "Always show" } ]
            delegate: QQC2.RadioButton {
                required property var modelData
                text: modelData.name
                enabled: !nullos.busy
                checked: nullos.barHiding === modelData.id
                QQC2.ButtonGroup.group: hideGroup
                onClicked: nullos.setBarHiding(modelData.id)
            }
        }
    }
}
