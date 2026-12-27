// Grid: a search bar, pinned apps as tiles (right-click for more), every app a click away,
// recent files, and you and the power button at the bottom.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import QtQuick.Window

Rectangle {
    id: menu
    required property var k
    property bool allApps: false
    property bool powerOpen: false
    property alias searchField: search      // the centred window sends typing here
    function reset() { allApps = false; powerOpen = false; search.text = ""; }
    implicitWidth: 560
    implicitHeight: 600
    color: menu.k.bg
    radius: 14

    component Tile: MouseArea {
        id: tile
        required property var model
        required property int index
        property var source
        property bool pinnable: false
        Layout.fillWidth: true
        Layout.preferredHeight: 84
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) appMenu.show(tile.source, tile.index, tile.model.favoriteId);
            else menu.k.launch(tile.source, tile.index);
        }
        Rectangle { anchors.fill: parent; radius: 10; color: tile.containsMouse ? menu.k.panel : "transparent" }
        ColumnLayout {
            anchors.centerIn: parent
            spacing: 6
            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 44; Layout.preferredHeight: 44
                radius: 12
                color: Qt.rgba(menu.k.accent.r, menu.k.accent.g, menu.k.accent.b, 0.12)
                Kirigami.Icon { anchors.centerIn: parent; width: 28; height: 28; source: tile.model.decoration }
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                Layout.maximumWidth: 80
                text: tile.model.display || ""
                color: menu.k.ink
                font.family: menu.k.sansFont; font.pixelSize: 12
                elide: Text.ElideRight
                horizontalAlignment: Text.AlignHCenter
            }
        }
        QQC2.ToolTip.visible: containsMouse && pinnable
        QQC2.ToolTip.text: "Right-click: pin, add to desktop, pin to taskbar"
        QQC2.ToolTip.delay: 800
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: 22
            spacing: 16

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 44
                radius: 22
                color: menu.k.panel
                border.width: 1; border.color: menu.k.accent
                RowLayout {
                    anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
                    spacing: 10
                    Kirigami.Icon { source: "search"; Layout.preferredWidth: 18; Layout.preferredHeight: 18; color: menu.k.accent; isMask: true }
                    TextInput {
                        id: search
                        Layout.fillWidth: true
                        color: menu.k.ink
                        selectionColor: menu.k.accent; selectedTextColor: menu.k.accentInk
                        font.family: menu.k.sansFont; font.pixelSize: 15
                        focus: true
                        Component.onCompleted: forceActiveFocus()
                        onTextChanged: menu.k.query = text
                        Accessible.name: "Search apps, files and settings"
                        Keys.onPressed: event => {
                            if (event.key === Qt.Key_Escape) { if (text) text = ""; else menu.k.close(); event.accepted = true; }
                            else if (event.key === Qt.Key_Down) { results.move(1); event.accepted = true; }
                            else if (event.key === Qt.Key_Up) { results.move(-1); event.accepted = true; }
                            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { results.activate(); event.accepted = true; }
                        }
                        Text { visible: !search.text; text: "Search apps, files, settings"; color: menu.k.quiet; font: search.font }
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
            }

            // pinned + recent
            ColumnLayout {
                visible: !menu.k.searching && !menu.allApps
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 12
                RowLayout {
                    Text { text: "Pinned"; color: menu.k.ink; font.family: menu.k.sansFont; font.pixelSize: 15; font.weight: Font.DemiBold; Layout.fillWidth: true }
                    Text {
                        text: "All apps ›"; color: menu.k.accent; font.family: menu.k.sansFont; font.pixelSize: 13
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: menu.allApps = true }
                    }
                }
                GridLayout {
                    columns: 6
                    columnSpacing: 4; rowSpacing: 4
                    Layout.fillWidth: true
                    Repeater {
                        model: menu.k.favorites
                        delegate: Tile { source: menu.k.favorites; pinnable: true; visible: index < 11 }
                    }
                    MouseArea {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 84
                        hoverEnabled: true
                        onClicked: menu.allApps = true
                        Rectangle { anchors.fill: parent; radius: 10; color: "transparent"; border.width: 1; border.color: menu.k.line }
                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 6
                            Text { Layout.alignment: Qt.AlignHCenter; text: "+"; color: menu.k.quiet; font.pixelSize: 26 }
                            Text { Layout.alignment: Qt.AlignHCenter; text: "Pin an app"; color: menu.k.quiet; font.family: menu.k.sansFont; font.pixelSize: 12 }
                        }
                    }
                }
                RowLayout {
                    Layout.topMargin: 4
                    Text { text: "Recent"; color: menu.k.ink; font.family: menu.k.sansFont; font.pixelSize: 15; font.weight: Font.DemiBold; Layout.fillWidth: true }
                }
                Text {
                    visible: !menu.k.recent || menu.k.recent.count === 0
                    text: "Files you open show up here"
                    color: menu.k.quiet; font.family: menu.k.sansFont; font.pixelSize: 13
                }
                GridLayout {
                    columns: 2
                    columnSpacing: 6; rowSpacing: 6
                    Layout.fillWidth: true
                    Repeater {
                        id: recentRepeater
                        model: menu.k.recent
                        delegate: MouseArea {
                            id: doc
                            required property int index
                            required property var model
                            visible: index < 4
                            Layout.fillWidth: true
                            Layout.preferredHeight: 52
                            hoverEnabled: true
                            onClicked: menu.k.launch(menu.k.recent, index)
                            Rectangle { anchors.fill: parent; radius: 10; color: menu.k.panel; border.width: doc.containsMouse ? 1 : 0; border.color: menu.k.accent }
                            RowLayout {
                                anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                                spacing: 10
                                Kirigami.Icon { source: doc.model.decoration; Layout.preferredWidth: 26; Layout.preferredHeight: 26 }
                                ColumnLayout {
                                    spacing: 0
                                    Layout.fillWidth: true
                                    Text { text: doc.model.display || ""; color: menu.k.ink; font.family: menu.k.sansFont; font.pixelSize: 13; elide: Text.ElideRight; Layout.fillWidth: true }
                                    Text { text: (doc.model.description || "").replace(menu.k.home, "~"); color: menu.k.quiet; font.family: menu.k.sansFont; font.pixelSize: 11; elide: Text.ElideMiddle; Layout.fillWidth: true }
                                }
                            }
                        }
                    }
                }
                Item { Layout.fillHeight: true }
            }

            // every app
            ColumnLayout {
                visible: !menu.k.searching && menu.allApps
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 8
                RowLayout {
                    Text {
                        text: "‹ Back"; color: menu.k.accent; font.family: menu.k.sansFont; font.pixelSize: 13
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: menu.allApps = false }
                    }
                    Text { text: "All apps · right-click for more"; color: menu.k.quiet; font.family: menu.k.sansFont; font.pixelSize: 13; Layout.fillWidth: true; horizontalAlignment: Text.AlignRight }
                }
                QQC2.ScrollView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    GridLayout {
                        width: menu.width - 60
                        columns: 6
                        columnSpacing: 4; rowSpacing: 4
                        Repeater {
                            model: menu.k.apps
                            delegate: Tile { source: menu.k.apps; pinnable: true }
                        }
                    }
                }
            }
        }

        // you, and power
        Rectangle {
            id: footer
            Layout.fillWidth: true
            Layout.preferredHeight: 68
            color: menu.k.dark ? "#0a0c13" : menu.k.panel
            radius: 14
            Rectangle { anchors { left: parent.left; right: parent.right; top: parent.top } height: 14; color: parent.color }
            Rectangle { anchors { left: parent.left; right: parent.right; top: parent.top } height: 1; color: menu.k.line }
            RowLayout {
                anchors { fill: parent; leftMargin: 22; rightMargin: 22 }
                spacing: 10
                Rectangle {
                    Layout.preferredWidth: 32; Layout.preferredHeight: 32
                    radius: 16; color: "transparent"; border.width: 2; border.color: menu.k.pink
                    Text { anchors.centerIn: parent; text: (menu.k.user.loginName || "?").charAt(0).toUpperCase(); color: menu.k.pink; font.family: menu.k.sansFont; font.pixelSize: 13 }
                }
                Text { text: menu.k.user.fullName || menu.k.user.loginName; color: menu.k.ink; font.family: menu.k.sansFont; font.pixelSize: 14; Layout.fillWidth: true }
                MouseArea {
                    id: powerButton
                    Layout.preferredWidth: 44; Layout.preferredHeight: 44
                    hoverEnabled: true
                    onClicked: menu.powerOpen = !menu.powerOpen
                    Accessible.role: Accessible.Button
                    Accessible.name: menu.powerOpen ? "Close power" : "Power"
                    Rectangle { anchors.fill: parent; radius: 22; color: menu.powerOpen ? menu.k.pink : menu.k.panel; border.width: 1; border.color: menu.k.line }
                    Kirigami.Icon { anchors.centerIn: parent; width: 20; height: 20; source: menu.powerOpen ? "window-close" : "system-shutdown"; color: menu.powerOpen ? menu.k.accentInk : menu.k.pink; isMask: true }
                }
            }
        }
    }
    // power: the choices in a small popup of their own, outside the menu's right edge, so
    // they don't cover the menu. It takes no keyboard focus, so the menu stays open behind it.
    // where the power popup hangs: an invisible marker on the menu's right edge, as tall as
    // the popup, its bottom just above the footer, so the popup opens outside the menu there
    Item {
        id: powerMarker
        x: menu.width - 1
        width: 1
        height: powerCol.implicitHeight + 12
        y: footer.y - height - 8
    }
    PlasmaCore.Dialog {
        id: powerPopup
        visualParent: powerMarker
        location: PlasmaCore.Types.LeftEdge     // "beside a left edge": Plasma puts it to the right
        type: PlasmaCore.Dialog.PopupMenu
        flags: Qt.WindowStaysOnTopHint | Qt.WindowDoesNotAcceptFocus
        hideOnWindowDeactivate: false
        visible: menu.powerOpen && menu.visible && menu.Window.window !== null && menu.Window.window.visible
        mainItem: Item {
            width: 170
            height: powerCol.implicitHeight + 12
            Column {
                id: powerCol
                anchors { fill: parent; margins: 6 }
                spacing: 4
                Repeater {
                    model: [["Lock", "lock", "system-lock-screen"], ["Sleep", "sleep", "system-suspend"], ["Sign out", "logout", "system-log-out"],
                            ["Restart", "restart", "system-reboot"], ["Shut down", "shutdown", "system-shutdown"]]
                    delegate: MouseArea {
                        id: choice
                        required property var modelData
                        readonly property bool bad: modelData[1] === "shutdown"
                        width: powerCol.width
                        height: 40
                        hoverEnabled: true
                        onClicked: menu.k.power(modelData[1])
                        Accessible.role: Accessible.Button
                        Accessible.name: modelData[0]
                        Rectangle {
                            anchors.fill: parent; radius: 6
                            color: choice.containsMouse ? (choice.bad ? menu.k.pink : Qt.rgba(menu.k.accent.r, menu.k.accent.g, menu.k.accent.b, 0.14)) : "transparent"
                        }
                        Row {
                            anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                            spacing: 10
                            Kirigami.Icon {
                                width: 18; height: 18; anchors.verticalCenter: parent.verticalCenter
                                source: choice.modelData[2]; isMask: true
                                color: choice.bad ? (choice.containsMouse ? menu.k.accentInk : menu.k.pink) : menu.k.ink
                            }
                            Text {
                                text: choice.modelData[0]
                                color: choice.bad ? (choice.containsMouse ? menu.k.accentInk : menu.k.pink) : menu.k.ink
                                font.family: menu.k.sansFont; font.pixelSize: 14
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }
                    }
                }
            }
        }
    }
    onVisibleChanged: if (!visible) powerOpen = false

    AppMenu { id: appMenu; k: menu.k }
}
