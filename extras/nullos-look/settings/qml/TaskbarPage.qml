// Taskbar: which wall, floating or full, and how it hides (null-bar).
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

SettingsPage {
    title: "Taskbar"
    message: nullos.error
    note: nullos.busy ? "Moving the bar…" : "Moving the bar rebuilds it and restarts the desktop for a moment."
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
