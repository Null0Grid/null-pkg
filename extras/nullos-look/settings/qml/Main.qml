// nullos Settings: Appearance (the mode) and Taskbar (wall, style, hiding). Each click
// applies at once through null-mode / null-bar; KDE's System Settings covers the rest.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

QQC2.ApplicationWindow {
    id: win
    visible: true
    width: Kirigami.Units.gridUnit * 46
    height: Kirigami.Units.gridUnit * 30
    minimumWidth: Kirigami.Units.gridUnit * 34
    minimumHeight: Kirigami.Units.gridUnit * 24
    title: "Settings"
    color: Kirigami.Theme.backgroundColor

    readonly property int gap: Kirigami.Units.largeSpacing
    property int page: 0

    // a tile you pick from: a little drawing over a name, outlined in the accent when chosen
    component Choice: QQC2.AbstractButton {
        id: ch
        property bool current: false
        property string name
        property string blurb
        default property alias art: artBox.data
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        enabled: !nullos.busy
        Accessible.name: name + (current ? ", selected" : "")
        contentItem: ColumnLayout {
            spacing: Kirigami.Units.smallSpacing
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: width * 10 / 16
                radius: 8
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06)
                border.width: ch.current ? 3 : 1
                border.color: ch.current ? Kirigami.Theme.highlightColor
                            : (ch.hovered ? Kirigami.Theme.textColor : Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.2))
                Item { id: artBox; anchors.fill: parent; anchors.margins: ch.current ? 5 : 3; clip: true }
            }
            RowLayout {
                spacing: Kirigami.Units.smallSpacing
                Kirigami.Icon { source: "checkmark"; visible: ch.current; color: Kirigami.Theme.highlightColor
                    Layout.preferredWidth: Kirigami.Units.iconSizes.small; Layout.preferredHeight: Kirigami.Units.iconSizes.small }
                QQC2.Label { text: ch.name; font.bold: true }
            }
            QQC2.Label { Layout.fillWidth: true; text: ch.blurb; visible: text.length > 0; wrapMode: Text.WordWrap; opacity: 0.7 }
        }
    }

    // a mini screen with the bar drawn on one wall, floating or full length
    component BarSketch: Item {
        property string edge: "bottom"
        property string style: "float"
        anchors.fill: parent
        readonly property bool side: edge !== "bottom"
        readonly property real t: Math.max(6, Math.min(width, height) * 0.11)   // bar thickness
        readonly property real m: style === "float" ? t * 0.6 : 0                // floating gap
        Rectangle {
            color: Kirigami.Theme.highlightColor
            radius: parent.style === "float" ? parent.t / 2 : 0
            width: parent.side ? parent.t : (parent.style === "full" ? parent.width : parent.width * 0.55)
            height: parent.side ? (parent.style === "full" ? parent.height : parent.height * 0.6) : parent.t
            x: parent.edge === "left" ? parent.m : parent.edge === "right" ? parent.width - width - parent.m : (parent.width - width) / 2
            y: parent.side ? (parent.height - height) / 2 : parent.height - height - parent.m
            // the icons, in the middle of the bar either way
            Row {
                visible: !parent.parent.side; anchors.centerIn: parent; spacing: 3
                Repeater { model: 5; Rectangle { width: 4; height: 4; radius: 1; color: Kirigami.Theme.highlightedTextColor } }
            }
            Column {
                visible: parent.parent.side; anchors.centerIn: parent; spacing: 3
                Repeater { model: 5; Rectangle { width: 4; height: 4; radius: 1; color: Kirigami.Theme.highlightedTextColor } }
            }
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // ---- sidebar
        Rectangle {
            Layout.fillHeight: true
            Layout.preferredWidth: Kirigami.Units.gridUnit * 11
            color: Kirigami.Theme.alternateBackgroundColor
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: win.gap
                spacing: Kirigami.Units.smallSpacing
                Kirigami.Heading { text: "Settings"; level: 1; Layout.bottomMargin: win.gap }
                Repeater {
                    model: [ { name: "Appearance", icon: "preferences-desktop-theme-global" },
                             { name: "Taskbar",    icon: "preferences-desktop-display" } ]
                    delegate: QQC2.ItemDelegate {
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        text: modelData.name
                        icon.name: modelData.icon
                        highlighted: win.page === index
                        onClicked: win.page = index
                    }
                }
                Item { Layout.fillHeight: true }
                QQC2.ItemDelegate {
                    Layout.fillWidth: true
                    text: "More settings"
                    icon.name: "preferences-system"
                    onClicked: nullos.openSystemSettings()
                    QQC2.ToolTip.text: "Wi-Fi, displays, sound and the rest, in KDE's System Settings"
                    QQC2.ToolTip.visible: hovered
                    QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay
                }
            }
        }
        Kirigami.Separator { Layout.fillHeight: true }

        // ---- pages
        QQC2.ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: availableWidth

            ColumnLayout {
                width: parent.width
                spacing: win.gap * 1.5

                Item { Layout.preferredHeight: win.gap }

                Kirigami.InlineMessage {
                    Layout.fillWidth: true
                    Layout.leftMargin: win.gap * 2; Layout.rightMargin: win.gap * 2
                    type: Kirigami.MessageType.Error
                    visible: nullos.error.length > 0
                    text: nullos.error
                }

                // ======== Appearance
                ColumnLayout {
                    visible: win.page === 0
                    Layout.fillWidth: true
                    Layout.leftMargin: win.gap * 2; Layout.rightMargin: win.gap * 2
                    spacing: win.gap
                    Kirigami.Heading { text: "Mode"; level: 2 }
                    RowLayout {
                        spacing: win.gap
                        Repeater {
                            model: [ { id: "dark",  name: "Dark",  blurb: "Cyan on near-black, tinted glass" },
                                     { id: "color", name: "Color", blurb: "Blue accents, light glass" },
                                     { id: "white", name: "White", blurb: "Black on white, solid" } ]
                            delegate: Choice {
                                required property var modelData
                                name: modelData.name
                                blurb: modelData.blurb
                                current: nullos.mode === modelData.id
                                onClicked: nullos.setMode(modelData.id)
                                Image {
                                    anchors.fill: parent
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    source: "file:///usr/share/plasma/look-and-feel/org.nullos." + modelData.id + ".desktop/contents/previews/preview.png"
                                }
                            }
                        }
                    }
                    QQC2.Label {
                        Layout.fillWidth: true; wrapMode: Text.WordWrap; opacity: 0.7
                        text: nullos.busy ? "Switching… the desktop restarts for a moment."
                                          : "Switching restarts the desktop for a moment. Open windows stay open."
                    }
                }

                // ======== Taskbar
                ColumnLayout {
                    visible: win.page === 1
                    Layout.fillWidth: true
                    Layout.leftMargin: win.gap * 2; Layout.rightMargin: win.gap * 2
                    spacing: win.gap

                    Kirigami.Heading { text: "Wall"; level: 2 }
                    RowLayout {
                        spacing: win.gap
                        Repeater {
                            model: [ { id: "left", name: "Left" }, { id: "bottom", name: "Bottom" }, { id: "right", name: "Right" } ]
                            delegate: Choice {
                                required property var modelData
                                name: modelData.name
                                current: nullos.barEdge === modelData.id
                                onClicked: nullos.placeBar(modelData.id, nullos.barStyle)
                                BarSketch { edge: modelData.id; style: nullos.barStyle }
                            }
                        }
                    }

                    Kirigami.Heading { text: "Style"; level: 2; Layout.topMargin: win.gap }
                    RowLayout {
                        spacing: win.gap
                        Choice {
                            name: "Floating"
                            blurb: "A rounded bar in the middle of the wall"
                            current: nullos.barStyle === "float"
                            onClicked: nullos.placeBar(nullos.barEdge, "float")
                            BarSketch { edge: nullos.barEdge; style: "float" }
                        }
                        Choice {
                            name: "Full"
                            blurb: "The whole wall, icons still in the middle"
                            current: nullos.barStyle === "full"
                            onClicked: nullos.placeBar(nullos.barEdge, "full")
                            BarSketch { edge: nullos.barEdge; style: "full" }
                        }
                        Item { Layout.fillWidth: true; Layout.preferredWidth: 1 }   // keeps tiles the same size as above
                    }

                    Kirigami.Heading { text: "Hiding"; level: 2; Layout.topMargin: win.gap }
                    QQC2.ButtonGroup { id: hideGroup }
                    Repeater {
                        model: [ { id: "dodge",    name: "Slide away when a window covers it" },
                                 { id: "autohide", name: "Hide until the pointer reaches the edge" },
                                 { id: "always",   name: "Always show" } ]
                        delegate: QQC2.RadioButton {
                            required property var modelData
                            text: modelData.name
                            enabled: !nullos.busy
                            checked: nullos.barHiding === modelData.id
                            QQC2.ButtonGroup.group: hideGroup
                            onClicked: nullos.setBarHiding(modelData.id)
                        }
                    }
                    QQC2.Label {
                        Layout.fillWidth: true; wrapMode: Text.WordWrap; opacity: 0.7
                        text: nullos.busy ? "Moving the bar…" : "Moving the bar rebuilds it and restarts the desktop for a moment."
                    }
                }

                Item { Layout.preferredHeight: win.gap }
            }
        }
    }
}
