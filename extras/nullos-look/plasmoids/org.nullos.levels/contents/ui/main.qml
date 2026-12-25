// Null Levels: the design's stacked  vol ▬ 62 / bri ▬ 80 / bat ▬ 97
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as P5

PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: "NoBackground"

    Loader { id: vol; source: "Volume.qml" }      // blank (--) if the volume module is missing
    P5.DataSource { id: pm; engine: "powermanagement"; connectedSources: ["Battery", "PowerDevil"]; interval: 5000 }

    readonly property real volume: vol.item ? (vol.item.muted ? 0 : vol.item.percent) : NaN
    readonly property real battery: pm.data["Battery"] && pm.data["Battery"]["Has Battery"] ? pm.data["Battery"]["Percent"] : NaN
    readonly property real brightness: {
        var d = pm.data["PowerDevil"]; if (!d || !d["Maximum Screen Brightness"]) return NaN
        return Math.round(d["Screen Brightness"] / d["Maximum Screen Brightness"] * 100)
    }

    fullRepresentation: ColumnLayout {
        spacing: 0
        Layout.minimumWidth: implicitWidth
        Layout.preferredWidth: implicitWidth
        component Level: Row {
            property string label; property real value; property color fill: Kirigami.Theme.highlightColor
            spacing: 6
            Text { text: label; width: 22; font.family: "JetBrains Mono"; font.pixelSize: 11; color: Kirigami.Theme.disabledTextColor; anchors.verticalCenter: parent.verticalCenter }
            Rectangle { width: 34; height: 4; radius: 2; anchors.verticalCenter: parent.verticalCenter
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.15)
                Rectangle { height: parent.height; radius: 2; color: fill
                    width: isNaN(value) ? 0 : parent.width * Math.max(0, Math.min(100, value)) / 100 } }
            Text { text: isNaN(value) ? "--" : Math.round(value); width: 22; font.family: "JetBrains Mono"; font.pixelSize: 11; color: Kirigami.Theme.textColor; anchors.verticalCenter: parent.verticalCenter }
        }
        Level { label: "vol"; value: root.volume }
        Level { label: "bri"; value: root.brightness }
        Level { label: "bat"; value: root.battery; fill: Kirigami.Theme.positiveTextColor }
    }
}
