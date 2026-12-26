// Appearance: the three nullos modes (null-mode).
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

SettingsPage {
    title: "Appearance"
    message: nullos.error
    note: nullos.busy ? "Switching… the desktop restarts for a moment."
                      : "Switching restarts the desktop for a moment. Open windows stay open."
    Section {
        title: "Mode"
        RowLayout {
            spacing: Kirigami.Units.largeSpacing
            Repeater {
                model: [ { id: "dark",  name: "Dark",  blurb: "Cyan on near-black, tinted glass" },
                         { id: "color", name: "Color", blurb: "Blue accents, light glass" },
                         { id: "white", name: "White", blurb: "Black on white, solid" } ]
                delegate: Choice {
                    required property var modelData
                    name: modelData.name
                    blurb: modelData.blurb
                    current: nullos.mode === modelData.id
                    onClicked: nullos.setMode(modelData.id)
                    Image {
                        anchors.fill: parent
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        source: "file:///usr/share/plasma/look-and-feel/org.nullos." + modelData.id + ".desktop/contents/previews/preview.png"
                    }
                }
            }
        }
    }
}
