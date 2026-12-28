// The main button for an app: Install, Update or Open, with a "working" state while it runs.
import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

QQC2.Button {
    id: b
    property var app: ({})
    property bool big: false
    readonly property string job: app && app.key ? (root.jobs[app.key] || "") : ""
    highlighted: !app.installed || app.update
    enabled: job === "" && !(app.source === "flathub" && !root.hasFlatpak)
    text: job === "install" ? "Installing…" : job === "update" ? "Updating…" : job === "remove" ? "Removing…"
        : job === "revert" ? "Going back…" : job !== "" ? "Working…"
        : !app.installed ? "Install" : app.update ? "Update" : "Open"
    font.pixelSize: big ? 15 : 13
    implicitHeight: big ? 42 : 34
    onClicked: !app.installed ? root.install(app) : app.update ? root.update(app) : root.open(app)
}
