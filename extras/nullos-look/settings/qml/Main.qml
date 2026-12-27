// nullos Settings: the window, the sidebar (grouped like KDE's) and the page area.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

QQC2.ApplicationWindow {
    id: win
    visible: true
    width: Kirigami.Units.gridUnit * 52
    height: Kirigami.Units.gridUnit * 36
    minimumWidth: Kirigami.Units.gridUnit * 38
    minimumHeight: Kirigami.Units.gridUnit * 24
    title: "Settings"
    color: Kirigami.Theme.backgroundColor

    readonly property var pages: [
        { header: "Network" },
        { id: "network",     name: "Wi-Fi & Network",      icon: "network-wireless",                file: "NetworkPage.qml" },
        { id: "signals",     name: "Bluetooth & Signals",  icon: "network-bluetooth",               file: "SignalsPage.qml" },
        { header: "Hardware" },
        { id: "display",     name: "Display",              icon: "preferences-desktop-display",     file: "DisplayPage.qml" },
        { id: "sound",       name: "Sound",                icon: "audio-volume-high",               file: "SoundPage.qml" },
        { id: "mouse",       name: "Mouse & Touchpad",     icon: "input-mouse",                     file: "MousePage.qml" },
        { id: "keyboard",    name: "Keyboard",             icon: "input-keyboard",                  file: "KeyboardPage.qml" },
        { id: "printers",    name: "Printers",             icon: "printer",                         file: "PrintersPage.qml" },
        { header: "Look" },
        { id: "appearance",  name: "Appearance",           icon: "preferences-desktop-theme-global", file: "AppearancePage.qml" },
        { id: "taskbar",     name: "Taskbar",              icon: "preferences-desktop-panel",       file: "TaskbarPage.qml" },
        { id: "login",       name: "Login & Loading",      icon: "preferences-system-login",        file: "LoginPage.qml" },
        { header: "Apps" },
        { id: "defaults",    name: "Default Apps",         icon: "preferences-desktop-default-applications", file: "DefaultAppsPage.qml" },
        { id: "apps",        name: "Apps & Updates",       icon: "system-software-update",          file: "AppsPage.qml" },
        { id: "autostart",   name: "Autostart",            icon: "system-run",                      file: "AutostartPage.qml" },
        { id: "notifications", name: "Notifications",      icon: "preferences-desktop-notification", file: "NotificationsPage.qml" },
        { header: "Security" },
        { id: "permissions", name: "Permissions",          icon: "preferences-system-privacy",      file: "PermissionsPage.qml" },
        { id: "locking",     name: "Screen Locking",       icon: "system-lock-screen",              file: "LockingPage.qml" },
        { header: "Language & Time" },
        { id: "region",      name: "Region & Language",    icon: "preferences-desktop-locale",      file: "RegionPage.qml" },
        { id: "spelling",    name: "Spell Check",          icon: "tools-check-spelling",            file: "SpellPage.qml" },
        { id: "datetime",    name: "Date & Time",          icon: "preferences-system-time",         file: "DateTimePage.qml" },
        { id: "daynight",    name: "Day-Night Cycle",      icon: "weather-clear-night",             file: "DayNightPage.qml" },
        { header: "System" },
        { id: "about",       name: "About this System",    icon: "help-about",                      file: "AboutPage.qml" },
        { id: "storage",     name: "Storage",              icon: "drive-harddisk",                  file: "StoragePage.qml" },
        { id: "a11y",        name: "Accessibility",        icon: "preferences-desktop-accessibility", file: "AccessibilityPage.qml" },
        { id: "power",       name: "Power Management",     icon: "preferences-system-power-management", file: "PowerPage.qml" },
        { id: "users",       name: "Users",                icon: "system-users",                    file: "UsersPage.qml" },
        { id: "session",     name: "Session",              icon: "system-log-out",                  file: "SessionPage.qml" }
    ]
    property string current: {
        for (var i = 0; i < pages.length; i++) if (pages[i].id && pages[i].id === startPage) return startPage
        return "network"
    }
    function fileOf(id) { for (var i = 0; i < pages.length; i++) if (pages[i].id === id) return pages[i].file; return "" }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        Rectangle {   // sidebar
            Layout.fillHeight: true
            Layout.preferredWidth: Kirigami.Units.gridUnit * 13
            color: Kirigami.Theme.alternateBackgroundColor
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Kirigami.Units.largeSpacing
                spacing: Kirigami.Units.smallSpacing
                Kirigami.Heading { text: "Settings"; level: 1; Layout.leftMargin: Kirigami.Units.smallSpacing }
                QQC2.TextField {   // search the page names
                    id: search
                    Layout.fillWidth: true
                    placeholderText: "Search"
                    onAccepted: { var hit = win.pages.filter(function (p) { return p.id && p.name.toLowerCase().indexOf(text.toLowerCase()) >= 0 }); if (hit.length) win.current = hit[0].id }
                }
                ListView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 1
                    QQC2.ScrollBar.vertical: QQC2.ScrollBar {}
                    model: win.pages.filter(function (p) {
                        return search.text === "" ? true : (p.id && p.name.toLowerCase().indexOf(search.text.toLowerCase()) >= 0)
                    })
                    delegate: Loader {
                        id: row
                        required property var modelData
                        width: ListView.view.width - Kirigami.Units.smallSpacing
                        sourceComponent: modelData.header ? headerC : itemC
                        Component {
                            id: headerC
                            Item {
                                implicitHeight: hdr.implicitHeight + Kirigami.Units.largeSpacing * 1.5
                                RowLayout {
                                    id: hdr
                                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: Kirigami.Units.smallSpacing }
                                    QQC2.Label { text: row.modelData.header; font.bold: true; opacity: 0.8 }
                                    Rectangle { Layout.fillWidth: true; implicitHeight: 1; opacity: 0.25; color: Kirigami.Theme.textColor }
                                }
                            }
                        }
                        Component {
                            id: itemC
                            QQC2.ItemDelegate {
                                text: row.modelData.name
                                icon.name: row.modelData.icon
                                highlighted: win.current === row.modelData.id
                                onClicked: win.current = row.modelData.id
                            }
                        }
                    }
                }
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
