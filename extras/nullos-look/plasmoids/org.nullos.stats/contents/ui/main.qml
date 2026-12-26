// Null Stats: the design's 2x2 readout  cpu 08%  cpu 46° / ram 39%  brd 38°
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.ksysguard.sensors as Sensors

PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation
    // on a left or right wall the bar is narrow: one column, smaller type
    readonly property bool side: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    Plasmoid.backgroundHints: "NoBackground"

    // the board sensor differs per machine; the first one that answers wins
    readonly property var boardSensors: ["lmsensors/acpitz-acpi-0/temp1", "lmsensors/nct6775-isa-0290/temp1",
                                         "lmsensors/it8628-isa-0a40/temp1", "acpi/thermal_zone0/temperature"]

    Sensors.Sensor { id: cpu;  sensorId: "cpu/all/usage";               updateRateLimit: 2000 }
    Sensors.Sensor { id: cpuT; sensorId: "cpu/all/averageTemperature";  updateRateLimit: 2000 }
    Sensors.Sensor { id: ram;  sensorId: "memory/physical/usedPercent"; updateRateLimit: 2000 }
    Repeater { id: boards; model: root.boardSensors
        delegate: Item { property alias s: sen; Sensors.Sensor { id: sen; sensorId: modelData; updateRateLimit: 4000 } } }

    function two(v) { return (v === undefined || isNaN(v)) ? "--" : String(Math.round(v)).padStart(2, "0") }
    function temp(v) { return (v === undefined || isNaN(v) || v <= 0) ? "--" : Math.round(v) + "°" }
    function board() {
        for (var i = 0; i < boards.count; i++) {
            var it = boards.itemAt(i); if (it && it.s.value > 0) return it.s.value
        }
        return NaN
    }

    fullRepresentation: GridLayout {
        columns: root.side ? 1 : 2
        rowSpacing: 0
        columnSpacing: Kirigami.Units.gridUnit
        Layout.alignment: Qt.AlignHCenter
        Layout.minimumWidth: implicitWidth
        Layout.preferredWidth: implicitWidth
        component Cell: Row {
            property string label; property string value
            spacing: root.side ? 4 : 6
            Text { text: label; font.family: "JetBrains Mono"; font.pixelSize: root.side ? 11 : 13; color: Kirigami.Theme.disabledTextColor }
            Text { text: value; font.family: "JetBrains Mono"; font.pixelSize: root.side ? 11 : 13; font.weight: Font.Medium; color: Kirigami.Theme.textColor }
        }
        Cell { label: "cpu"; value: root.two(cpu.value) + "%" }
        Cell { label: "cpu"; value: root.temp(cpuT.value) }
        Cell { label: "ram"; value: root.two(ram.value) + "%" }
        Cell { label: "brd"; value: root.temp(root.board()) }
    }
}
