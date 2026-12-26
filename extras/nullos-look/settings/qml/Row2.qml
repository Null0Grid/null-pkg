// One line in a Section: a label on the left, the control(s) on the right.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

RowLayout {
    id: row
    property string label
    property string sub
    default property alias controls: right.data
    Layout.fillWidth: true
    spacing: Kirigami.Units.largeSpacing
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 0
        QQC2.Label { text: row.label; Layout.fillWidth: true; elide: Text.ElideRight }
        QQC2.Label { text: row.sub; visible: row.sub.length > 0; opacity: 0.65; font: Kirigami.Theme.smallFont; Layout.fillWidth: true; elide: Text.ElideRight }
    }
    RowLayout { id: right; spacing: Kirigami.Units.smallSpacing }
}
