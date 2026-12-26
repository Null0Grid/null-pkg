// Users: your picture (~/.face.icon), full name (chfn) and password (chpasswd, the new
// password on its stdin). Changes that need root ask for your password through pkexec.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Dialogs
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

SettingsPage {
    id: pg
    title: "Users"
    property string fullName: ""
    property bool admin: false
    property int stamp: 0               // bumps to reload the picture
    property string okText: ""

    function refresh() {
        var f = nullos.read("getent", ["passwd", nullos.userName]).trim().split(":")
        fullName = f.length > 4 ? f[4].split(",")[0] : ""
        var groups = nullos.read("id", ["-nG"]).trim().split(/\s+/)
        admin = groups.indexOf("wheel") >= 0 || groups.indexOf("sudo") >= 0
    }
    Component.onCompleted: refresh()
    Connections {
        target: nullos
        function onPictureChanged() { pg.stamp++ }
        function onDone(tag, code, out) {
            if (tag !== "name" && tag !== "passwd") return
            if (code === 0) pg.okText = tag === "name" ? "Name saved" : "Password changed"
            else if (code !== 126) pg.message = out || "That didn't work"
            pg.refresh()
        }
    }
    FileDialog {
        id: pick
        title: "Choose a picture"
        nameFilters: ["Images (*.png *.jpg *.jpeg *.webp *.svg)"]
        onAccepted: if (!nullos.setPicture(selectedFile)) pg.message = "Couldn't copy that picture"
    }

    Kirigami.InlineMessage {
        Layout.fillWidth: true
        type: Kirigami.MessageType.Positive
        visible: pg.okText.length > 0
        text: pg.okText
        showCloseButton: true
        onVisibleChanged: if (!visible) pg.okText = ""
    }

    Section {
        title: "You"
        RowLayout {
            spacing: Kirigami.Units.largeSpacing * 2
            Rectangle {
                Layout.preferredWidth: Kirigami.Units.gridUnit * 5; Layout.preferredHeight: Layout.preferredWidth
                radius: width / 2
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.08)
                clip: true
                Image {
                    id: face
                    anchors.fill: parent
                    fillMode: Image.PreserveAspectCrop
                    cache: false
                    source: nullos.exists(nullos.home + "/.face.icon") ? "file://" + nullos.home + "/.face.icon?" + pg.stamp : ""
                }
                Kirigami.Icon { anchors.centerIn: parent; width: parent.width * 0.6; height: width; source: "user-identity"; visible: face.status !== Image.Ready }
            }
            ColumnLayout {
                Kirigami.Heading { text: pg.fullName || nullos.userName; level: 2 }
                QQC2.Label { text: nullos.userName + "  ·  " + (pg.admin ? "Administrator" : "Standard account"); opacity: 0.7 }
                QQC2.Button { text: "Change picture…"; icon.name: "camera-photo"; onClicked: pick.open() }
            }
        }
    }

    Section {
        title: "Name"
        RowLayout {
            Layout.fillWidth: true
            QQC2.TextField { id: nameField; Layout.fillWidth: true; text: pg.fullName; placeholderText: "Your full name" }
            QQC2.Button {
                text: "Save"
                enabled: nameField.text !== pg.fullName && !/[:,=\n]/.test(nameField.text)
                onClicked: nullos.start("name", "pkexec", ["/usr/bin/chfn", "-f", nameField.text, nullos.userName])
            }
        }
    }

    Section {
        title: "Password"
        QQC2.Label { text: "You'll be asked for your current password to confirm."; opacity: 0.7; Layout.fillWidth: true; wrapMode: Text.WordWrap }
        Kirigami.PasswordField { id: pw1; Layout.fillWidth: true; placeholderText: "New password" }
        Kirigami.PasswordField { id: pw2; Layout.fillWidth: true; placeholderText: "New password again"; onAccepted: change.clicked() }
        RowLayout {
            QQC2.Label {
                Layout.fillWidth: true; opacity: 0.8
                text: pw2.text.length > 0 && pw1.text !== pw2.text ? "The two don't match" : pw1.text.length > 0 && pw1.text.length < 8 ? "Use at least 8 characters" : ""
                color: Kirigami.Theme.negativeTextColor
            }
            QQC2.Button {
                id: change
                text: "Change password"
                enabled: pw1.text.length >= 8 && pw1.text === pw2.text && pw1.text.indexOf("\n") < 0
                onClicked: {
                    nullos.start("passwd", "pkexec", ["/usr/sbin/chpasswd"], nullos.userName + ":" + pw1.text + "\n")
                    pw1.text = ""; pw2.text = ""
                }
            }
        }
    }
}
