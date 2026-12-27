// nullos Settings: the window, the sidebar and the page area.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

QQC2.ApplicationWindow {
    id: win
    visible: true
    width: Kirigami.Units.gridUnit * 50
    height: Kirigami.Units.gridUnit * 34
    minimumWidth: Kirigami.Units.gridUnit * 36
    minimumHeight: Kirigami.Units.gridUnit * 24
    title: "Settings"
    color: Kirigami.Theme.backgroundColor

    readonly property var pages: [
        { id: "network",    name: "Wi-Fi & Network", icon: "network-wireless",               file: "NetworkPage.qml" },
        { id: "signals",    name: "Bluetooth & Signals", icon: "network-bluetooth",          file: "SignalsPage.qml" },
        { id: "display",    name: "Display",         icon: "preferences-desktop-display",    file: "DisplayPage.qml" },
        { id: "sound",      name: "Sound",           icon: "audio-volume-high",              file: "SoundPage.qml" },
        { sep: true },
        { id: "appearance", name: "Appearance",      icon: "preferences-desktop-theme-global", file: "AppearancePage.qml" },
        { id: "taskbar",    name: "Taskbar",         icon: "preferences-desktop-panel",      file: "TaskbarPage.qml" },
        { sep: true },
        { id: "defaults",   name: "Default Apps",    icon: "preferences-desktop-default-applications", file: "DefaultAppsPage.qml" },
        { id: "apps",       name: "Apps & Updates",  icon: "system-software-update",         file: "AppsPage.qml" },
        { id: "users",      name: "Users",           icon: "system-users",                   file: "UsersPage.qml" },
        { id: "about",      name: "About",           icon: "help-about",                     file: "AboutPage.qml" }
    ]
    property string current: {
        for (var i = 0; i < pages.length; i++) if (pages[i].id === startPage) return startPage
        return "network"
    }
    function fileOf(id) { for (var i = 0; i < pages.length; i++) if (pages[i].id === id) return pages[i].file; return "" }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        Rectangle {   // sidebar
            Layout.fillHeight: true
            Layout.preferredWidth: Kirigami.Units.gridUnit * 12
            color: Kirigami.Theme.alternateBackgroundColor
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Kirigami.Units.largeSpacing
                spacing: 2
                Kirigami.Heading { text: "Settings"; level: 1; Layout.bottomMargin: Kirigami.Units.largeSpacing; Layout.leftMargin: Kirigami.Units.smallSpacing }
                Repeater {
                    model: win.pages
                    delegate: QQC2.ItemDelegate {
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredHeight: modelData.sep ? Kirigami.Units.largeSpacing : -1
                        enabled: !modelData.sep
                        opacity: 1
                        text: modelData.sep ? "" : modelData.name
                        icon.name: modelData.icon || ""
                        highlighted: !modelData.sep && win.current === modelData.id
                        background.visible: !modelData.sep
                        onClicked: win.current = modelData.id
                    }
                }
                Item { Layout.fillHeight: true }
            }
        }
        Kirigami.Separator { Layout.fillHeight: true }

        Loader {   // the page; each opens fresh, so it shows the system as it is now
            Layout.fillWidth: true
            Layout.fillHeight: true
            source: win.fileOf(win.current)
        }
    }
}
