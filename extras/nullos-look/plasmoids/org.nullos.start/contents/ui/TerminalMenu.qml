// Terminal: a prompt to type into, pinned apps as key caps (Alt + the letter opens one),
// recent files as lines, power as words.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Rectangle {
    id: menu
    required property var k
    implicitWidth: 660
    implicitHeight: col.implicitHeight + 40
    color: k.bg
    radius: 8

    // the first letter of each pinned app that isn't taken yet
    function keyFor(i) {
        const used = [];
        for (let j = 0; j <= i && j < pins.count; j++) {
            const item = pins.itemAt(j);
            if (!item) continue;
            const name = (item.name || "").toUpperCase();
            let key = "";
            for (const ch of name) if (/[A-Z0-9]/.test(ch) && !used.includes(ch)) { key = ch; break; }
            used.push(key);
            if (j === i) return key;
        }
        return "";
    }

    ColumnLayout {
        id: col
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 20 }
        spacing: 16

        ColumnLayout {
            spacing: 4
            Text {
                textFormat: Text.StyledText
                text: "┌──(<b><font color='" + menu.k.accent + "'>" + menu.k.user.loginName + "</font></b>@" + (menu.k.user.host || "nullos") + ")-[start]"
                color: menu.k.quiet
                font.family: menu.k.monoFont; font.pixelSize: 14
            }
            RowLayout {
                spacing: 10
                Text { text: "└─$"; color: menu.k.quiet; font.family: menu.k.monoFont; font.pixelSize: 20 }
                TextInput {
                    id: search
                    Layout.fillWidth: true
                    color: menu.k.ink
                    selectionColor: menu.k.accent; selectedTextColor: menu.k.accentInk
                    font.family: menu.k.monoFont; font.pixelSize: 20
                    focus: true
                    Component.onCompleted: forceActiveFocus()
                    onTextChanged: menu.k.query = text
                    Accessible.name: "Search apps, files and commands"
                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Escape) { menu.k.close(); event.accepted = true; }
                        else if (event.key === Qt.Key_Down) { results.move(1); event.accepted = true; }
                        else if (event.key === Qt.Key_Up) { results.move(-1); event.accepted = true; }
                        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { results.activate(); event.accepted = true; }
                        else if ((event.modifiers & Qt.AltModifier) && event.text) {
                            const want = event.text.toUpperCase();
                            for (let i = 0; i < pins.count; i++) if (menu.keyFor(i) === want) { menu.k.launch(menu.k.favorites, i); event.accepted = true; return; }
                        }
                    }
                    Text {
                        visible: !search.text
                        text: "type to run, search or open"
                        color: menu.k.quiet
                        font: search.font
                    }
                }
            }
        }

        // searching: the results
        Results {
            id: results
            appMenu: appMenu
            k: menu.k
            monoText: true
            visible: menu.k.searching
            Layout.fillWidth: true
            Layout.preferredHeight: 320
        }

        // not searching: pinned and recent
        ColumnLayout {
            visible: !menu.k.searching
            spacing: 8
            Text { text: "PINNED · Alt + the key"; color: menu.k.quiet; font.family: menu.k.monoFont; font.pixelSize: 12; font.letterSpacing: 1 }
            GridLayout {
                columns: 4
                columnSpacing: 8; rowSpacing: 8
                Layout.fillWidth: true
                Repeater {
                    id: pins
                    model: menu.k.favorites
                    delegate: MouseArea {
                        id: pin
                        required property int index
                        required property var model
                        readonly property string name: model.display || ""
                        visible: index < 8
                        Layout.fillWidth: true
                        Layout.preferredHeight: 48
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton) appMenu.show(menu.k.favorites, index, pin.model.favoriteId);
                            else menu.k.launch(menu.k.favorites, index);
                        }
                        Rectangle {
                            anchors.fill: parent
                            radius: 6
                            color: menu.k.panel
                            border.width: 1
                            border.color: pin.containsMouse ? menu.k.accent : menu.k.line
                        }
                        RowLayout {
                            anchors { fill: parent; leftMargin: 12; rightMargin: 8 }
                            spacing: 10
                            Rectangle {
                                Layout.preferredWidth: 24; Layout.preferredHeight: 24
                                radius: 4; color: "transparent"
                                border.width: 1; border.color: pin.containsMouse ? menu.k.accent : menu.k.quiet
                                Text { anchors.centerIn: parent; text: menu.keyFor(pin.index); color: pin.containsMouse ? menu.k.accent : menu.k.quiet; font.family: menu.k.monoFont; font.pixelSize: 12; font.bold: true }
                            }
                            Text { text: pin.name; color: menu.k.ink; font.family: menu.k.monoFont; font.pixelSize: 14; elide: Text.ElideRight; Layout.fillWidth: true }
                        }
                    }
                }
            }
            Text {
                visible: pins.count === 0
                text: "nothing pinned yet: search for an app and right-click it to pin it"
                color: menu.k.quiet; font.family: menu.k.monoFont; font.pixelSize: 13
            }

            Text { text: "RECENT"; color: menu.k.quiet; font.family: menu.k.monoFont; font.pixelSize: 12; font.letterSpacing: 1; Layout.topMargin: 8 }
            Repeater {
                model: menu.k.recent
                delegate: MouseArea {
                    id: doc
                    required property int index
                    required property var model
                    visible: index < 4
                    Layout.fillWidth: true
                    Layout.preferredHeight: 34
                    hoverEnabled: true
                    onClicked: menu.k.launch(menu.k.recent, index)
                    Rectangle { anchors.fill: parent; radius: 4; color: doc.containsMouse ? Qt.rgba(menu.k.accent.r, menu.k.accent.g, menu.k.accent.b, 0.12) : "transparent" }
                    RowLayout {
                        anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                        Text { text: ">"; color: doc.containsMouse ? menu.k.accent : menu.k.quiet; font.family: menu.k.monoFont; font.pixelSize: 14 }
                        Text { text: doc.model.display || ""; color: menu.k.ink; font.family: menu.k.monoFont; font.pixelSize: 14; elide: Text.ElideRight; Layout.fillWidth: true }
                        Text { text: (doc.model.description || "").replace(menu.k.home, "~"); color: menu.k.quiet; font.family: menu.k.monoFont; font.pixelSize: 12; elide: Text.ElideMiddle; Layout.maximumWidth: 240 }
                    }
                }
            }
        }

        Rectangle { Layout.fillWidth: true; height: 1; color: menu.k.line }
        RowLayout {
            Layout.fillWidth: true
            Text { text: "↑↓ move · ⏎ open · esc close"; color: menu.k.quiet; font.family: menu.k.monoFont; font.pixelSize: 13; Layout.fillWidth: true }
            Repeater {
                model: [["lock", "lock"], ["sleep", "sleep"], ["sign out", "logout"], ["restart", "restart"], ["shut down", "shutdown"]]
                delegate: Text {
                    required property var modelData
                    text: modelData[0]
                    color: modelData[1] === "shutdown" ? menu.k.pink : menu.k.accent
                    font.family: menu.k.monoFont; font.pixelSize: 13
                    font.underline: hover.hovered
                    Layout.leftMargin: 14
                    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: menu.k.power(modelData[1]) }
                    Accessible.role: Accessible.Button
                    Accessible.name: text
                }
            }
        }
    }
    AppMenu { id: appMenu; k: menu.k }
}
