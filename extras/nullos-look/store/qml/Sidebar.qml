// The sidebar: NULL STORE, search, the pages, categories, Install from file.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Rectangle {
    color: Kirigami.Theme.alternateBackgroundColor
    component NavItem: QQC2.ItemDelegate {
        id: n
        property string iconName: ""
        property bool current: false
        property int count: 0
        Layout.fillWidth: true
        implicitHeight: 40
        highlighted: current
        Accessible.name: text + (count ? ", " + count : "")
        contentItem: RowLayout {
            spacing: 10
            Kirigami.Icon { source: n.iconName; implicitWidth: 18; implicitHeight: 18; color: n.current ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor; isMask: true }
            QQC2.Label { text: n.text; Layout.fillWidth: true; color: n.current ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor; font.weight: n.current ? Font.Medium : Font.Normal }
            Rectangle {
                visible: n.count > 0
                implicitWidth: Math.max(22, badge.implicitWidth + 12); implicitHeight: 22; radius: 11
                color: "#ff2e88"
                QQC2.Label { id: badge; anchors.centerIn: parent; text: n.count; color: "#0a0a0f"; font.pixelSize: 12; font.weight: Font.Bold }
            }
        }
        background: Rectangle {
            radius: 8
            color: n.current ? Qt.rgba(Kirigami.Theme.highlightColor.r, Kirigami.Theme.highlightColor.g, Kirigami.Theme.highlightColor.b, 0.14)
                 : n.hovered ? Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06) : "transparent"
        }
    }
    ColumnLayout {
        anchors.fill: parent; anchors.margins: 14
        spacing: 4
        RowLayout {
            Layout.margins: 6; Layout.bottomMargin: 14
            spacing: 10
            Rectangle {
                width: 36; height: 36; radius: 10
                color: Qt.rgba(Kirigami.Theme.highlightColor.r, Kirigami.Theme.highlightColor.g, Kirigami.Theme.highlightColor.b, 0.14)
                // our own logo, built in (the bag with the Null mark), in the mode's accent
                Kirigami.Icon { anchors.centerIn: parent; width: 24; height: 24; source: "qrc:/icons/nullos-store.svg"; color: Kirigami.Theme.highlightColor; isMask: true }
            }
            QQC2.Label { text: "NULL STORE"; font.family: "Silkscreen"; font.pixelSize: 17; font.letterSpacing: 0.7; color: Kirigami.Theme.highlightColor }
        }
        Kirigami.SearchField {
            Layout.fillWidth: true; Layout.bottomMargin: 10
            placeholderText: "Search apps"
            text: root.query
            onAccepted: root.search(text)
            delaySearch: true
            onTextChanged: if (text !== root.query && text.length > 1) root.search(text)
        }
        NavItem { text: "Discover"; iconName: "go-home"; current: root.appKey === "" && root.page === "home"; onClicked: root.go("home") }
        NavItem { text: "Search"; iconName: "search"; current: root.appKey === "" && root.page === "search"; onClicked: root.search(root.query) }
        NavItem { text: "Installed"; iconName: "view-list-icons"; current: root.appKey === "" && root.page === "installed"; onClicked: root.go("installed") }
        NavItem { text: "Updates"; iconName: "view-refresh"; count: root.updates.length; onClicked: root.go("installed") }
        QQC2.Label { text: "CATEGORIES"; opacity: 0.6; font.pixelSize: 12; font.letterSpacing: 0.5; Layout.topMargin: 16; Layout.leftMargin: 10; Layout.bottomMargin: 4 }
        Repeater {
            model: root.categories
            NavItem {
                implicitHeight: 34
                text: modelData.name
                current: root.appKey === "" && root.page === "search" && root.category === modelData.key
                onClicked: root.showCategory(modelData.key)
            }
        }
        Item { Layout.fillHeight: true }
        QQC2.Button {
            Layout.fillWidth: true
            text: "Install from file…"; icon.name: "document-import"
            flat: true
            onClicked: fileDialog.open()
        }
    }
}
