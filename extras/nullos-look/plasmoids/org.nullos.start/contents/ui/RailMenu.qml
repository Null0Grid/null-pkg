// Rail: a slim rail (all apps, pinned, recent files, your files, you, power) beside an A–Z
// list. Typing anywhere searches.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

Rectangle {
    id: menu
    required property var k
    property string view: "all"       // all, pinned or recent
    property bool powerOpen: false
    implicitWidth: 440
    implicitHeight: 580
    color: menu.k.bg
    radius: 14
    clip: true

    component RailButton: MouseArea {
        id: rb
        property string icon
        property bool on: false
        property color tint: menu.k.quiet
        property string label
        Layout.preferredWidth: 44; Layout.preferredHeight: 44
        Layout.alignment: Qt.AlignHCenter
        hoverEnabled: true
        Accessible.role: Accessible.Button
        Accessible.name: label
        QQC2.ToolTip.visible: containsMouse
        QQC2.ToolTip.text: label
        QQC2.ToolTip.delay: 500
        Rectangle { anchors.fill: parent; radius: 10; color: rb.on ? Qt.rgba(menu.k.accent.r, menu.k.accent.g, menu.k.accent.b, 0.16) : rb.containsMouse ? menu.k.panel : "transparent" }
        Rectangle { visible: rb.on; width: 3; height: 24; radius: 2; color: menu.k.accent; anchors { left: parent.left; verticalCenter: parent.verticalCenter } }
        Kirigami.Icon { anchors.centerIn: parent; width: 20; height: 20; source: rb.icon; color: rb.on ? menu.k.accent : rb.tint; isMask: true }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        Rectangle {
            Layout.preferredWidth: 64
            Layout.fillHeight: true
            color: menu.k.dark ? "#08090e" : menu.k.panel
            ColumnLayout {
                anchors { fill: parent; topMargin: 16; bottomMargin: 16 }
                spacing: 6
                Kirigami.Icon { Layout.alignment: Qt.AlignHCenter; Layout.preferredWidth: 34; Layout.preferredHeight: 34; source: "nullos-start" }
                Item { Layout.preferredHeight: 12 }
                RailButton { icon: "view-grid"; label: "All apps"; on: menu.view === "all" && !menu.k.searching; onClicked: { search.text = ""; menu.view = "all" } }
                RailButton { icon: "starred-symbolic"; label: "Pinned"; on: menu.view === "pinned" && !menu.k.searching; onClicked: { search.text = ""; menu.view = "pinned" } }
                RailButton { icon: "document-open-recent"; label: "Recent files"; on: menu.view === "recent" && !menu.k.searching; onClicked: { search.text = ""; menu.view = "recent" } }
                RailButton { icon: "folder"; label: "Your files"; onClicked: menu.k.openHome() }
                Item { Layout.fillHeight: true }
                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: 40; Layout.preferredHeight: 40
                    radius: 20; color: "transparent"; border.width: 2; border.color: menu.k.pink
                    Text { anchors.centerIn: parent; text: (menu.k.user.loginName || "?").charAt(0).toUpperCase(); color: menu.k.pink; font.family: menu.k.sansFont; font.pixelSize: 14 }
                    Accessible.name: "Signed in as " + menu.k.user.loginName
                }
                RailButton { icon: "system-shutdown"; label: "Power"; tint: menu.k.pink; on: menu.powerOpen; onClicked: menu.powerOpen = !menu.powerOpen }
            }
            Rectangle { anchors { right: parent.right; top: parent.top; bottom: parent.bottom } width: 1; color: menu.k.line }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            Rectangle {
                Layout.fillWidth: true
                Layout.margins: 16
                Layout.preferredHeight: 44
                radius: 8
                color: menu.k.panel
                Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 2; color: menu.k.accent }
                RowLayout {
                    anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                    spacing: 10
                    Kirigami.Icon { source: "search"; Layout.preferredWidth: 16; Layout.preferredHeight: 16; color: menu.k.accent; isMask: true }
                    TextInput {
                        id: search
                        Layout.fillWidth: true
                        color: menu.k.ink
                        selectionColor: menu.k.accent; selectedTextColor: menu.k.accentInk
                        font.family: menu.k.sansFont; font.pixelSize: 15
                        focus: true
                        Component.onCompleted: forceActiveFocus()
                        onTextChanged: menu.k.query = text
                        Accessible.name: "Search apps"
                        Keys.onPressed: event => {
                            if (event.key === Qt.Key_Escape) { if (text) text = ""; else menu.k.close(); event.accepted = true; }
                            else if (event.key === Qt.Key_Down) { results.move(1); event.accepted = true; }
                            else if (event.key === Qt.Key_Up) { results.move(-1); event.accepted = true; }
                            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { results.activate(); event.accepted = true; }
                        }
                        Text { visible: !search.text; text: "Search"; color: menu.k.quiet; font: search.font }
                    }
                }
            }

            // power choices, over the list while open
            GridLayout {
                visible: menu.powerOpen
                Layout.fillWidth: true
                Layout.leftMargin: 16; Layout.rightMargin: 16; Layout.bottomMargin: 8
                columns: 2
                columnSpacing: 8; rowSpacing: 8
                Repeater {
                    model: [["Lock", "lock"], ["Sleep", "sleep"], ["Sign out", "logout"], ["Restart", "restart"], ["Shut down", "shutdown"]]
                    delegate: QQC2.Button {
                        required property var modelData
                        text: modelData[0]
                        Layout.fillWidth: true
                        onClicked: menu.k.power(modelData[1])
                    }
                }
            }

            Results {
                id: results
                appMenu: appMenu
                k: menu.k
                visible: menu.k.searching
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.leftMargin: 10; Layout.rightMargin: 10
                rowHeight: 36
            }

            ListView {
                id: list
                visible: !menu.k.searching
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.leftMargin: 10; Layout.rightMargin: 10
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: menu.view === "pinned" ? menu.k.favorites : menu.view === "recent" ? menu.k.recent : menu.k.apps
                section.property: menu.view === "all" ? "display" : ""
                section.criteria: ViewSection.FirstCharacter
                section.delegate: Text {
                    required property string section
                    text: section.toUpperCase()
                    color: menu.k.accent
                    font.family: menu.k.monoFont; font.pixelSize: 12
                    leftPadding: 8; topPadding: 8; bottomPadding: 4
                }
                QQC2.ScrollBar.vertical: QQC2.ScrollBar {}
                delegate: MouseArea {
                    id: row
                    required property int index
                    required property var model
                    width: ListView.view.width
                    height: 36
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton && menu.view !== "recent") appMenu.show(list.model, index, row.model.favoriteId);
                        else menu.k.launch(list.model, index);
                    }
                    Rectangle { anchors.fill: parent; radius: 6; color: row.containsMouse ? Qt.rgba(menu.k.accent.r, menu.k.accent.g, menu.k.accent.b, 0.12) : "transparent" }
                    RowLayout {
                        anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                        spacing: 12
                        Kirigami.Icon { source: row.model.decoration; Layout.preferredWidth: 20; Layout.preferredHeight: 20 }
                        Text { text: row.model.display || ""; color: menu.k.ink; font.family: menu.k.sansFont; font.pixelSize: 14; elide: Text.ElideRight; Layout.fillWidth: true }
                        Text {
                            visible: menu.view === "all" && menu.k.favorites.isFavorite(row.model.favoriteId || "")
                            text: "pinned"; color: menu.k.quiet; font.family: menu.k.monoFont; font.pixelSize: 11
                        }
                    }
                }
                Text {
                    anchors.centerIn: parent
                    visible: list.count === 0
                    text: menu.view === "pinned" ? "Right-click an app to pin it" : menu.view === "recent" ? "No recent files" : ""
                    color: menu.k.quiet; font.family: menu.k.sansFont; font.pixelSize: 13
                }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: menu.k.line }
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 18; Layout.rightMargin: 18
                Layout.preferredHeight: 36
                Text { text: (menu.k.apps ? menu.k.apps.count : 0) + " apps"; color: menu.k.quiet; font.family: menu.k.monoFont; font.pixelSize: 12; Layout.fillWidth: true }
                Text { text: "right-click: more"; color: menu.k.quiet; font.family: menu.k.monoFont; font.pixelSize: 12 }
            }
        }
    }
    AppMenu { id: appMenu; k: menu.k }
}
