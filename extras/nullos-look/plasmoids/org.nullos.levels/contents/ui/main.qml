// Null Levels: the design's stacked  vol ▬ 62 / bri ▬ 80 / bat ▬ 97
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as P5

PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation
    // on a left or right wall: "vol 62" over a full-width level, so it fits the narrow bar
    readonly property bool side: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    Plasmoid.backgroundHints: "NoBackground"

    Loader { id: vol; source: "Volume.qml" }      // blank (--) if the volume module is missing
    P5.DataSource { id: pm; engine: "powermanagement"; connectedSources: ["Battery", "PowerDevil"]; interval: 5000 }

    readonly property real volume: vol.item ? (vol.item.muted ? 0 : vol.item.percent) : NaN
    readonly property real battery: pm.data["Battery"] && pm.data["Battery"]["Has Battery"] ? pm.data["Battery"]["Percent"] : NaN
    readonly property real brightness: {
        var d = pm.data["PowerDevil"]; if (!d || !d["Maximum Screen Brightness"]) return NaN
        return Math.round(d["Screen Brightness"] / d["Maximum Screen Brightness"] * 100)
    }

    // a level's bar: the track, filled to the value
    component Track: Rectangle {
        property real value; property color fill
        height: 4; radius: 2
        color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.15)
        Rectangle { height: parent.height; radius: 2; color: parent.fill
            width: isNaN(parent.value) ? 0 : parent.width * Math.max(0, Math.min(100, parent.value)) / 100 }
    }
    component Level: Item {
        id: lv
        property string label; property real value; property color fill: Kirigami.Theme.highlightColor
        readonly property string shown: isNaN(value) ? "--" : String(Math.round(value))
        implicitWidth: root.side ? 48 : 90
        implicitHeight: root.side ? 18 : 14
        Layout.alignment: Qt.AlignHCenter
        Row {   // on the bottom bar:  vol ▬ 62
            visible: !root.side; spacing: 6; anchors.verticalCenter: parent.verticalCenter
            Text { text: lv.label; width: 22; font.family: "JetBrains Mono"; font.pixelSize: 11; color: Kirigami.Theme.disabledTextColor; anchors.verticalCenter: parent.verticalCenter }
            Track { width: 34; value: lv.value; fill: lv.fill; anchors.verticalCenter: parent.verticalCenter }
            Text { text: lv.shown; width: 22; font.family: "JetBrains Mono"; font.pixelSize: 11; color: Kirigami.Theme.textColor; anchors.verticalCenter: parent.verticalCenter }
        }
        Column {   // on a side wall:  vol 62 / ▬▬▬
            visible: root.side; spacing: 2; width: parent.width
            Row { spacing: 4; anchors.horizontalCenter: parent.horizontalCenter
                Text { text: lv.label; font.family: "JetBrains Mono"; font.pixelSize: 10; color: Kirigami.Theme.disabledTextColor }
                Text { text: lv.shown; font.family: "JetBrains Mono"; font.pixelSize: 10; color: Kirigami.Theme.textColor } }
            Track { width: parent.width; value: lv.value; fill: lv.fill }
        }
    }

    fullRepresentation: ColumnLayout {
        Layout.minimumWidth: implicitWidth
        Layout.preferredWidth: implicitWidth
        spacing: root.side ? 4 : 0
        Level { label: "vol"; value: root.volume }
        Level { label: "bri"; value: root.brightness }
        Level { label: "bat"; value: root.battery; fill: Kirigami.Theme.positiveTextColor }
    }
}
