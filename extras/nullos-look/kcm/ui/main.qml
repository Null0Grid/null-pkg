// nullos page: pick a mode, place the bar. Each click applies straight away.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: root
    implicitWidth: Kirigami.Units.gridUnit * 32
    implicitHeight: Kirigami.Units.gridUnit * 26

    readonly property var modes: [
        { id: "dark",  name: "Dark",  blurb: "Cyan on near-black, tinted glass" },
        { id: "color", name: "Color", blurb: "Bright blue accents, light glass" },
        { id: "white", name: "White", blurb: "Black on white, solid" }
    ]

    ColumnLayout {
        spacing: Kirigami.Units.largeSpacing * 2

        Kirigami.InlineMessage {
            Layout.fillWidth: true
            type: Kirigami.MessageType.Error
            visible: kcm.error.length > 0
            text: kcm.error
        }

        Kirigami.Heading { level: 2; text: "Mode" }

        RowLayout {
            Layout.fillWidth: true
            spacing: Kirigami.Units.largeSpacing
            Repeater {
                model: root.modes
                delegate: QQC2.ItemDelegate {
                    id: card
                    required property var modelData
                    readonly property bool current: kcm.mode === modelData.id
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    enabled: !kcm.busy
                    checkable: true
                    checked: current
                    onClicked: kcm.setMode(modelData.id)
                    Accessible.name: modelData.name + (current ? ", current mode" : "")
                    contentItem: ColumnLayout {
                        spacing: Kirigami.Units.smallSpacing
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: width * 9 / 16
                            radius: Kirigami.Units.cornerRadius
                            color: "transparent"
                            border.width: card.current ? 3 : 1
                            border.color: card.current ? Kirigami.Theme.highlightColor : Kirigami.Theme.disabledTextColor
                            Image {
                                anchors.fill: parent
                                anchors.margins: card.current ? 4 : 2
                                fillMode: Image.PreserveAspectCrop
                                source: "file:///usr/share/plasma/look-and-feel/org.nullos." + card.modelData.id + ".desktop/contents/previews/preview.png"
                                asynchronous: true
                            }
                        }
                        RowLayout {
                            Kirigami.Icon {
                                source: "checkmark"
                                visible: card.current
                                Layout.preferredWidth: Kirigami.Units.iconSizes.small
                                Layout.preferredHeight: Kirigami.Units.iconSizes.small
                            }
                            QQC2.Label { text: card.modelData.name; font.bold: true }
                        }
                        QQC2.Label {
                            Layout.fillWidth: true
                            text: card.modelData.blurb
                            wrapMode: Text.WordWrap
                            opacity: 0.7
                        }
                    }
                }
            }
        }

        QQC2.Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: kcm.busy ? "Switching… the desktop restarts for a moment."
                           : "Switching mode restarts the desktop for a moment. Open windows stay."
        }

        Kirigami.Separator { Layout.fillWidth: true }

        Kirigami.FormLayout {
            Layout.fillWidth: true
            enabled: !kcm.busy

            RowLayout {
                Kirigami.FormData.label: "Bar position:"
                QQC2.ButtonGroup { id: posGroup }
                Repeater {
                    model: [ { id: "left", name: "Left" }, { id: "center", name: "Center" }, { id: "right", name: "Right" } ]
                    delegate: QQC2.Button {
                        required property var modelData
                        text: modelData.name
                        checkable: true
                        checked: kcm.barPosition === modelData.id
                        QQC2.ButtonGroup.group: posGroup
                        onClicked: kcm.setBarPosition(modelData.id)
                    }
                }
            }

            QQC2.ButtonGroup { id: hideGroup }
            QQC2.RadioButton {
                Kirigami.FormData.label: "Bar hiding:"
                text: "Slide away when a window covers it"
                checked: kcm.barHiding === "dodge"
                QQC2.ButtonGroup.group: hideGroup
                onClicked: kcm.setBarHiding("dodge")
            }
            QQC2.RadioButton {
                text: "Hide until the pointer reaches the bottom"
                checked: kcm.barHiding === "autohide"
                QQC2.ButtonGroup.group: hideGroup
                onClicked: kcm.setBarHiding("autohide")
            }
            QQC2.RadioButton {
                text: "Always show"
                checked: kcm.barHiding === "always"
                QQC2.ButtonGroup.group: hideGroup
                onClicked: kcm.setBarHiding("always")
            }
        }
    }
}
