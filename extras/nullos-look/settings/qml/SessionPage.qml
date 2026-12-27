// Session: what happens when you sign in and out (ksmserverrc), and the leave buttons.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "Kcfg.js" as Kcfg

SettingsPage {
    id: pg
    title: "Session"
    property string loginMode: "restorePreviousLogout"
    property bool confirm: true
    readonly property var modes: [ { v: "restorePreviousLogout", name: "Reopen the apps from last time" },
                                   { v: "restoreSavedSession",   name: "Reopen a session I saved" },
                                   { v: "emptySession",          name: "Start with nothing open" } ]

    function refresh() {
        loginMode = Kcfg.get(nullos, "ksmserverrc", ["General"], "loginMode", "restorePreviousLogout")
        confirm = Kcfg.get(nullos, "ksmserverrc", ["General"], "confirmLogout", true) === "true"
    }
    function leave(method) {
        nullos.start("leave", "dbus-send", ["--session", "--type=method_call", "--dest=org.kde.Shutdown", "/Shutdown", "org.kde.Shutdown." + method])
    }
    Component.onCompleted: refresh()
    Connections {
        target: nullos
        function onDone(tag, code, out) {
            if (tag === "session") { if (code !== 0) pg.message = out; pg.refresh() }
            else if ((tag === "leave" || tag === "save") && code !== 0) pg.message = out
        }
    }

    Section {
        title: "Signing in"
        QQC2.ButtonGroup { id: lm }
        Repeater {
            model: pg.modes
            delegate: QQC2.RadioButton {
                required property var modelData
                text: modelData.name
                checked: pg.loginMode === modelData.v
                QQC2.ButtonGroup.group: lm
                onClicked: nullos.start("session", "kwriteconfig6", Kcfg.set("ksmserverrc", ["General"], "loginMode", modelData.v))
            }
        }
        Row2 {
            visible: pg.loginMode === "restoreSavedSession"
            label: "Save what's open now"
            QQC2.Button { text: "Save session"; onClicked: nullos.start("save", "dbus-send", ["--session", "--type=method_call", "--dest=org.kde.ksmserver", "/KSMServer", "org.kde.KSMServerInterface.saveCurrentSession"]) }
        }
    }

    Section {
        title: "Signing out"
        Row2 {
            label: "Ask before signing out, restarting or shutting down"
            QQC2.Switch { checked: pg.confirm; onToggled: nullos.start("session", "kwriteconfig6", Kcfg.set("ksmserverrc", ["General"], "confirmLogout", checked)) }
        }
        RowLayout {
            spacing: Kirigami.Units.largeSpacing
            QQC2.Button { text: "Sign out"; icon.name: "system-log-out"; onClicked: pg.leave("logout") }
            QQC2.Button { text: "Restart"; icon.name: "system-reboot"; onClicked: pg.leave("logoutAndReboot") }
            QQC2.Button { text: "Shut down"; icon.name: "system-shutdown"; onClicked: pg.leave("logoutAndShutdown") }
        }
    }
}
