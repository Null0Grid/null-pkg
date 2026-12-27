// HUD: covers the screen. Pinned apps on a ring around the Null mark, search in the middle,
// the power button at the top of the ring (lock, sleep, restart, shut down), the clock and
// you in the corners, every app a click away. Esc steps back, then closes.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.private.kicker as Kicker
import org.kde.kirigami as Kirigami

Kicker.DashboardWindow {
    id: hud
    required property var k
    property bool powerOpen: false
    property bool allApps: false

    backgroundColor: "transparent"
    keyEventProxy: search

    function reset() { powerOpen = false; allApps = false; search.text = ""; search.forceActiveFocus(); }
    onVisibleChanged: reset()
    onActiveChanged: if (!active && visible) visible = false
    onKeyEscapePressed: {
        if (powerOpen) powerOpen = false;
        else if (allApps) allApps = false;
        else if (search.text) search.text = "";
        else visible = false;
    }

    mainItem: MouseArea {
        id: root
        anchors.fill: parent
        onClicked: hud.visible = false

        readonly property real u: Math.max(0.8, Math.min(width / 1920, height / 1080) * 1.25)
        readonly property real cx: width / 2
        readonly property real cy: height / 2 - 30 * u
        readonly property real r: 210 * u

        Rectangle { anchors.fill: parent; color: hud.k.dark ? "#06070b" : hud.k.bg; opacity: 0.94 }
        Canvas {     // the faint grid
            anchors.fill: parent
            opacity: 0.06
            onPaint: {
                const c = getContext("2d"); c.strokeStyle = hud.k.accent; c.lineWidth = 1;
                for (let x = 0; x < width; x += 40) { c.beginPath(); c.moveTo(x, 0); c.lineTo(x, height); c.stroke(); }
                for (let y = 0; y < height; y += 40) { c.beginPath(); c.moveTo(0, y); c.lineTo(width, y); c.stroke(); }
            }
        }

        // the rings
        Rectangle { x: root.cx - root.r; y: root.cy - root.r; width: root.r * 2; height: width; radius: width / 2; color: "transparent"; border.width: 1; border.color: Qt.rgba(hud.k.accent.r, hud.k.accent.g, hud.k.accent.b, 0.3); visible: !hud.allApps }
        Rectangle { x: root.cx - root.r * 0.86; y: root.cy - root.r * 0.86; width: root.r * 1.72; height: width; radius: width / 2; color: "transparent"; border.width: 1; border.color: Qt.rgba(hud.k.accent.r, hud.k.accent.g, hud.k.accent.b, 0.18); visible: !hud.allApps }
        Rectangle {
            id: core
            visible: !hud.allApps
            x: root.cx - root.r * 0.6; y: root.cy - root.r * 0.6; width: root.r * 1.2; height: width; radius: width / 2
            color: hud.k.dark ? "#0a0c13" : hud.k.panel
            border.width: 1; border.color: Qt.rgba(hud.k.accent.r, hud.k.accent.g, hud.k.accent.b, 0.55)
            MouseArea { anchors.fill: parent }   // a click inside doesn't close
        }

        // the middle: search, results, or the power choices
        ColumnLayout {
            visible: !hud.powerOpen && !hud.k.searching && !hud.allApps
            anchors { horizontalCenter: core.horizontalCenter; verticalCenter: core.verticalCenter; verticalCenterOffset: -24 * root.u }
            spacing: 12 * root.u
            Kirigami.Icon { Layout.alignment: Qt.AlignHCenter; Layout.preferredWidth: 64 * root.u; Layout.preferredHeight: 64 * root.u; source: "nullos-start" }
            Text { Layout.alignment: Qt.AlignHCenter; text: "IDENTIFY APP"; color: hud.k.quiet; font.family: hud.k.monoFont; font.pixelSize: 11 * root.u; font.letterSpacing: 3 }
        }
        Item {
            id: searchLine
            visible: !hud.powerOpen && !hud.allApps
            width: 180 * root.u; height: 30 * root.u
            x: root.cx - width / 2
            y: hud.k.searching ? root.cy - root.r * 0.5 : core.y + core.height * 0.7
            Text { id: prompt; text: ">"; color: hud.k.pink; font.family: hud.k.monoFont; font.pixelSize: 15 * root.u; anchors.verticalCenter: parent.verticalCenter }
            TextInput {
                id: search
                anchors { left: prompt.right; leftMargin: 6; right: parent.right; verticalCenter: parent.verticalCenter }
                color: hud.k.ink
                font.family: hud.k.monoFont; font.pixelSize: 15 * root.u
                selectionColor: hud.k.accent; selectedTextColor: hud.k.accentInk
                focus: true
                onTextChanged: hud.k.query = text
                Accessible.name: "Search apps"
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Down) { results.move(1); event.accepted = true; }
                    else if (event.key === Qt.Key_Up) { results.move(-1); event.accepted = true; }
                    else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { results.activate(); event.accepted = true; }
                }
                Text { visible: !search.text; text: "search"; color: hud.k.quiet; font: search.font }
            }
            Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 2; color: hud.k.pink }
        }
        Results {
            id: results
            appMenu: appMenu
            k: hud.k
            monoText: true
            visible: hud.k.searching && !hud.powerOpen && !hud.allApps
            width: root.r * 1.05; height: root.r * 0.85
            x: root.cx - width / 2; y: searchLine.y + searchLine.height + 10
            rowHeight: 34 * root.u
        }
        ColumnLayout {
            visible: hud.powerOpen
            anchors { horizontalCenter: core.horizontalCenter; verticalCenter: core.verticalCenter }
            spacing: 10 * root.u
            Text { Layout.alignment: Qt.AlignHCenter; text: "POWER"; color: hud.k.pink; font.family: hud.k.monoFont; font.pixelSize: 11 * root.u; font.letterSpacing: 3 }
            GridLayout {
                columns: 2
                columnSpacing: 8 * root.u; rowSpacing: 8 * root.u
                Repeater {
                    model: [["lock", "lock"], ["sleep", "sleep"], ["restart", "restart"], ["shut down", "shutdown"]]
                    delegate: MouseArea {
                        id: choice
                        required property var modelData
                        required property int index
                        readonly property bool bad: modelData[1] === "shutdown"
                        Layout.preferredWidth: 96 * root.u; Layout.preferredHeight: 44 * root.u
                        hoverEnabled: true
                        onClicked: hud.k.power(modelData[1])
                        Accessible.role: Accessible.Button
                        Accessible.name: modelData[0]
                        Rectangle {
                            anchors.fill: parent; radius: 6
                            color: choice.bad ? hud.k.pink : (hud.k.dark ? "#0c0e16" : hud.k.bg)
                            border.width: 1
                            border.color: choice.bad ? hud.k.pink : choice.containsMouse || choice.index === 0 ? hud.k.accent : Qt.rgba(hud.k.accent.r, hud.k.accent.g, hud.k.accent.b, 0.5)
                        }
                        Text {
                            anchors.centerIn: parent
                            text: choice.modelData[0]
                            color: choice.bad ? hud.k.accentInk : choice.index === 0 ? hud.k.accent : hud.k.ink
                            font.family: hud.k.monoFont; font.pixelSize: 13 * root.u; font.bold: choice.bad
                        }
                    }
                }
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "cancel"; color: hud.k.quiet; font.family: hud.k.monoFont; font.pixelSize: 12 * root.u
                TapHandler { onTapped: hud.powerOpen = false }
            }
        }

        // the ring: power at the top, then the first seven pinned apps clockwise
        component Node: MouseArea {
            id: node
            property real angle: 0
            property string label
            property var icon
            property color tint: hud.k.accent
            property bool filled: false
            width: 64 * root.u; height: 64 * root.u + 24 * root.u
            x: root.cx + root.r * Math.sin(angle * Math.PI / 180) - width / 2
            y: root.cy - root.r * Math.cos(angle * Math.PI / 180) - 32 * root.u
            hoverEnabled: true
            visible: !hud.allApps
            Accessible.role: Accessible.Button
            Accessible.name: label
            Rectangle {
                id: disc
                width: 64 * root.u; height: width; radius: width / 2
                anchors.horizontalCenter: parent.horizontalCenter
                color: node.filled ? node.tint : (hud.k.dark ? "#0c0e16" : hud.k.bg)
                border.width: node.containsMouse ? 2 : 1
                border.color: node.containsMouse ? node.tint : Qt.rgba(node.tint.r, node.tint.g, node.tint.b, 0.55)
                Kirigami.Icon { anchors.centerIn: parent; width: 28 * root.u; height: width; source: node.icon }
            }
            Rectangle {
                anchors { horizontalCenter: parent.horizontalCenter; top: disc.bottom; topMargin: 4 }
                width: lbl.implicitWidth + 12; height: lbl.implicitHeight + 2; radius: 3
                color: hud.k.dark ? "#06070b" : hud.k.bg
                Text { id: lbl; anchors.centerIn: parent; text: node.label.toUpperCase(); color: node.filled || node.containsMouse ? node.tint : hud.k.ink; font.family: hud.k.monoFont; font.pixelSize: 11 * root.u }
            }
        }
        Node {
            angle: 0
            label: "power"
            icon: "system-shutdown"
            tint: hud.k.pink
            filled: hud.powerOpen
            onClicked: hud.powerOpen = !hud.powerOpen
        }
        Repeater {
            model: hud.k.favorites
            delegate: Node {
                required property int index
                required property var model
                visible: index < 7 && !hud.allApps
                angle: 45 * (index + 1)
                label: model.display || ""
                icon: model.decoration
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: mouse => {
                    if (mouse.button === Qt.RightButton) appMenu.show(hud.k.favorites, index, model.favoriteId);
                    else hud.k.launch(hud.k.favorites, index);
                }
            }
        }

        // every app
        QQC2.ScrollView {
            visible: hud.allApps
            anchors { fill: parent; leftMargin: parent.width * 0.15; rightMargin: parent.width * 0.15; topMargin: 120 * root.u; bottomMargin: 140 * root.u }
            MouseArea { anchors.fill: parent }
            GridLayout {
                width: root.width * 0.7 - 20
                columns: Math.max(4, Math.floor(width / (110 * root.u)))
                columnSpacing: 8; rowSpacing: 8
                Repeater {
                    model: hud.allApps ? hud.k.apps : null
                    delegate: MouseArea {
                        id: app
                        required property int index
                        required property var model
                        Layout.fillWidth: true
                        Layout.preferredHeight: 100 * root.u
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton) appMenu.show(hud.k.apps, index, app.model.favoriteId);
                            else hud.k.launch(hud.k.apps, index);
                        }
                        Rectangle { anchors.fill: parent; radius: 8; color: app.containsMouse ? Qt.rgba(hud.k.accent.r, hud.k.accent.g, hud.k.accent.b, 0.12) : "transparent" }
                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 6
                            Kirigami.Icon { Layout.alignment: Qt.AlignHCenter; Layout.preferredWidth: 44 * root.u; Layout.preferredHeight: 44 * root.u; source: app.model.decoration }
                            Text { Layout.alignment: Qt.AlignHCenter; Layout.maximumWidth: 100 * root.u; text: app.model.display || ""; color: hud.k.ink; font.family: hud.k.monoFont; font.pixelSize: 11 * root.u; elide: Text.ElideRight }
                        }
                    }
                }
            }
        }

        AppMenu { id: appMenu; k: hud.k }

        // corners
        ColumnLayout {
            x: 48 * root.u; y: 40 * root.u
            spacing: 4
            Text { id: clock; color: hud.k.ink; font.family: hud.k.monoFont; font.pixelSize: 30 * root.u; font.weight: Font.Medium }
            Text { id: day; color: hud.k.quiet; font.family: hud.k.monoFont; font.pixelSize: 12 * root.u }
            Timer {
                interval: 1000; repeat: true; running: hud.visible; triggeredOnStart: true
                onTriggered: { const d = new Date(); clock.text = Qt.formatTime(d, "hh:mm"); day.text = Qt.formatDate(d, "ddd d MMM").toUpperCase(); }
            }
        }
        Rectangle {
            anchors { right: parent.right; top: parent.top; rightMargin: 48 * root.u; topMargin: 44 * root.u }
            width: who.implicitWidth + 14; height: who.implicitHeight; color: "transparent"
            Rectangle { anchors { right: parent.right; top: parent.top; bottom: parent.bottom } width: 2; color: hud.k.accent }
            Column {
                id: who
                anchors.right: parent.right; anchors.rightMargin: 14
                spacing: 8
                Text { anchors.right: parent.right; textFormat: Text.StyledText; text: "<font color='" + hud.k.quiet + "'>user</font> " + hud.k.user.loginName; color: hud.k.ink; font.family: hud.k.monoFont; font.pixelSize: 12 * root.u }
                Text { anchors.right: parent.right; textFormat: Text.StyledText; text: "<font color='" + hud.k.quiet + "'>apps</font> " + (hud.k.apps ? hud.k.apps.count : 0); color: hud.k.ink; font.family: hud.k.monoFont; font.pixelSize: 12 * root.u }
            }
        }
        Rectangle {
            anchors { left: parent.left; bottom: parent.bottom; leftMargin: 48 * root.u; bottomMargin: 120 * root.u }
            width: all.implicitWidth + 14; height: all.implicitHeight; color: "transparent"
            Rectangle { anchors { left: parent.left; top: parent.top; bottom: parent.bottom } width: 2; color: hud.k.accent }
            Column {
                id: all
                x: 14
                spacing: 6
                Text { text: hud.allApps ? "RING" : "ALL APPS"; color: hud.k.quiet; font.family: hud.k.monoFont; font.pixelSize: 12 * root.u }
                Text {
                    text: hud.allApps ? "‹ back" : "browse " + (hud.k.apps ? hud.k.apps.count : 0) + " ›"
                    color: hud.k.accent; font.family: hud.k.monoFont; font.pixelSize: 14 * root.u
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: hud.allApps = !hud.allApps }
                }
            }
        }
    }
}
