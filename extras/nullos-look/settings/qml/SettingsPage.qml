// The frame every page uses: a scrolling column with the page's title and an error line.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

QQC2.ScrollView {
    id: page
    property string title
    property string message          // an error to show at the top; "" hides it
    property string note             // a quiet line under the title
    default property alias content: col.data
    readonly property int gap: Kirigami.Units.largeSpacing
    contentWidth: availableWidth
    QQC2.ScrollBar.horizontal.policy: QQC2.ScrollBar.AlwaysOff

    ColumnLayout {
        width: page.availableWidth
        spacing: 0
        ColumnLayout {
            id: col
            Layout.fillWidth: true
            Layout.margins: page.gap * 2
            spacing: page.gap * 1.5
            Kirigami.Heading { text: page.title; level: 1 }
            QQC2.Label { visible: page.note.length > 0; text: page.note; opacity: 0.7; wrapMode: Text.WordWrap; Layout.fillWidth: true; Layout.topMargin: -page.gap }
            Kirigami.InlineMessage {
                Layout.fillWidth: true
                type: Kirigami.MessageType.Error
                visible: page.message.length > 0
                text: page.message
                showCloseButton: true
                onVisibleChanged: if (!visible) page.message = ""
            }
        }
    }
}
