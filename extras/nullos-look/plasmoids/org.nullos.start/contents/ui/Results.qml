// Search results, the same in every look: up and down move, Enter opens.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

ListView {
    id: list
    required property var k
    property bool monoText: false
    property int rowHeight: 40
    property var appMenu: null           // right-click: pin, add to desktop, pin to taskbar
    model: k.results
    clip: true
    currentIndex: 0
    boundsBehavior: Flickable.StopAtBounds
    function activate() { if (count > 0) k.launch(k.results, Math.max(0, currentIndex)); }
    function move(d) { if (count > 0) currentIndex = Math.max(0, Math.min(count - 1, currentIndex + d)); }
    onCountChanged: currentIndex = 0
    delegate: MouseArea {
        id: row
        required property int index
        required property var model
        width: ListView.view.width
        height: list.rowHeight
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onEntered: list.currentIndex = index
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) { if (list.appMenu) list.appMenu.show(list.k.results, index, row.model.favoriteId); }
            else list.k.launch(list.k.results, index);
        }
        Rectangle {
            anchors.fill: parent
            radius: 4
            color: row.index === list.currentIndex ? Qt.rgba(list.k.accent.r, list.k.accent.g, list.k.accent.b, 0.14) : "transparent"
        }
        RowLayout {
            anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
            spacing: 10
            Kirigami.Icon { source: row.model.decoration; Layout.preferredWidth: 22; Layout.preferredHeight: 22 }
            Text {
                text: row.model.display || ""
                color: list.k.ink
                font.family: list.monoText ? list.k.monoFont : list.k.sansFont
                font.pixelSize: 14
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            Text {
                text: row.model.description || ""
                color: list.k.quiet
                font.family: list.monoText ? list.k.monoFont : list.k.sansFont
                font.pixelSize: 12
                elide: Text.ElideMiddle
                Layout.maximumWidth: list.width * 0.4
            }
        }
    }
    Text {
        anchors.centerIn: parent
        visible: list.count === 0
        text: "nothing found"
        color: list.k.quiet
        font.family: list.monoText ? list.k.monoFont : list.k.sansFont
        font.pixelSize: 13
    }
}
