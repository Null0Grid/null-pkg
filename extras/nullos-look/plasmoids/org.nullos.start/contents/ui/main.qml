/*
    Null Start: the nullos start menu, in one of four looks (Plasmoid.configuration.style):
    terminal, grid and rail open from the bar; hud covers the screen. Settings > Taskbar picks
    it (null-bar start <style>); KDE's own menu (Kickoff) is the fifth choice there.
    Apps, search, recent files and pinned apps come from Plasma's own Kicker models, the same
    ones Kickoff uses; power goes through Plasma's session management.
    SPDX-License-Identifier: GPL-3.0-only
*/
import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import QtCore
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.private.kicker as Kicker
import org.kde.plasma.private.sessions as Sessions
import org.kde.coreaddons as KCoreAddons
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: start

    readonly property string style: ["terminal", "grid", "rail", "hud"].includes(Plasmoid.configuration.style) ? Plasmoid.configuration.style : "grid"
    readonly property bool isHud: style === "hud"
    // Grid and HUD open in their own window over the screen (Grid centred above the bar, like
    // Windows); Terminal and Rail open beside the button like a normal Plasma menu
    readonly property bool windowed: isHud || style === "grid"

    // the nullos look, from the mode's color scheme
    readonly property bool dark: Kirigami.ColorUtils.brightnessForColor(Kirigami.Theme.backgroundColor) === Kirigami.ColorUtils.Dark
    readonly property bool mono: !dark && Kirigami.ColorUtils.brightnessForColor(Kirigami.Theme.highlightColor) === Kirigami.ColorUtils.Dark
                                 && Kirigami.Theme.highlightColor.hslSaturation < 0.1
    readonly property color bg: dark ? "#0c0e16" : "#ffffff"
    readonly property color panel: dark ? "#11141e" : (mono ? "#ffffff" : "#eef6fc")
    readonly property color ink: dark ? "#e8ecf5" : (mono ? "#000000" : "#1d2b3a")
    readonly property color quiet: dark ? "#8b92a8" : (mono ? "#000000" : "#4a5f73")
    readonly property color accent: dark ? "#00e5ff" : (mono ? "#000000" : "#1f6fa8")
    readonly property color accentInk: dark ? "#0a0a0f" : "#ffffff"
    readonly property color pink: dark ? "#ff2e88" : (mono ? "#000000" : "#b3265e")
    readonly property color line: dark ? Qt.rgba(1, 1, 1, 0.12) : (mono ? "#000000" : Qt.rgba(0.11, 0.17, 0.23, 0.15))
    readonly property string monoFont: "Null Mono"
    readonly property string sansFont: "Space Grotesk"

    // what the looks share
    property string query: ""
    readonly property bool searching: query.trim() !== ""
    readonly property var apps: appsReady ? rootModel.modelForRow(0) : null
    property bool appsReady: false
    readonly property var results: runnerModel.count > 0 ? runnerModel.modelForRow(0) : null
    readonly property var favorites: rootModel.favoritesModel
    readonly property string home: StandardPaths.writableLocation(StandardPaths.HomeLocation)

    function launch(model, row) {
        if (model && row >= 0) model.trigger(row, "", null);
        close();
    }
    function close() {
        query = "";
        if (hudWindow) hudWindow.visible = false;
        if (gridWindow) gridWindow.visible = false;
        start.expanded = false;
    }
    function togglePin(favoriteId) {
        if (!favoriteId) return;
        if (favorites.isFavorite(favoriteId)) favorites.removeFavorite(favoriteId);
        else favorites.addFavorite(favoriteId, -1);
    }
    // Add to desktop / Pin to taskbar: Plasma's own actions on the app's entry
    function addLauncher(model, row, action) {
        if (model && row >= 0) model.trigger(row, action, null);
    }
    function power(what) {
        close();
        switch (what) {
        case "lock": session.lock(); break;
        case "sleep": session.suspend(); break;
        case "logout": session.requestLogout(); break;
        case "restart": session.requestReboot(); break;
        case "shutdown": session.requestShutdown(); break;
        }
    }
    function openHome() { Qt.openUrlExternally("file://" + home); close(); }

    Kicker.RootModel {
        id: rootModel
        autoPopulate: false
        appletInterface: start
        appNameFormat: 0
        flat: true
        sorted: true
        showSeparators: false
        showTopLevelItems: true
        showAllApps: true
        showAllAppsCategorized: false
        showRecentApps: false
        showRecentDocs: false
        showPowerSession: false
        showFavoritesPlaceholder: false
        Component.onCompleted: {
            favoritesModel.initForClient("org.nullos.start.favorites")
            if (!Plasmoid.configuration.favoritesPortedToKAstats) {
                // first run: the nullos apps, then the usual ones (missing ones are skipped)
                if (favoritesModel.count < 1)
                    favoritesModel.portOldFavorites(["applications:null-file-phosphor.desktop", "applications:org.kde.konsole.desktop",
                        "applications:nullos-settings.desktop", "applications:md.obsidian.Obsidian.desktop",
                        "applications:code.desktop", "applications:nvim.desktop", "applications:discord.desktop",
                        "applications:steam.desktop", "applications:org.kde.spectacle.desktop"]);
                Plasmoid.configuration.favoritesPortedToKAstats = true;
            }
            refresh();
            start.appsReady = true;
        }
    }
    Kicker.RunnerModel {
        id: runnerModel
        appletInterface: start
        mergeResults: true
        favoritesModel: rootModel.favoritesModel
        query: start.query
        runners: ["krunner_services", "krunner_systemsettings", "krunner_sessions", "krunner_powerdevil",
                  "baloosearch", "locations", "calculator", "unitconverter"]
    }
    Kicker.RecentUsageModel {
        id: recentDocs
        favoritesModel: rootModel.favoritesModel
        shownItems: Kicker.RecentUsageModel.OnlyDocs
    }
    readonly property alias recent: recentDocs
    Sessions.SessionManagement { id: session }
    readonly property alias session: session
    KCoreAddons.KUser { id: me }
    readonly property alias user: me

    Plasmoid.icon: Plasmoid.configuration.icon || "nullos-start"
    toolTipMainText: "Start"
    toolTipSubText: "Apps, search and power"

    // the Null mark in the bar: a square as thick as the bar, like KDE's own menu button
    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property bool inPanel: [PlasmaCore.Types.TopEdge, PlasmaCore.Types.RightEdge, PlasmaCore.Types.BottomEdge,
                                     PlasmaCore.Types.LeftEdge].includes(Plasmoid.location)
    compactRepresentation: MouseArea {
        id: button
        property bool wasExpanded
        readonly property real side: !start.inPanel ? Kirigami.Units.iconSizes.large
                                     : start.vertical ? (parent ? parent.width : Kirigami.Units.iconSizes.large)
                                                      : (parent ? parent.height : Kirigami.Units.iconSizes.large)
        Layout.minimumWidth: start.vertical ? -1 : side
        Layout.minimumHeight: start.vertical ? side : -1
        Layout.preferredWidth: side
        Layout.preferredHeight: side
        Layout.maximumWidth: start.vertical ? Infinity : side
        Layout.maximumHeight: start.vertical ? side : Infinity
        hoverEnabled: true
        onPressed: wasExpanded = start.expanded
        onClicked: {
            if (start.windowed) start.toggleWindow(button);
            else start.expanded = !wasExpanded;
        }
        Kirigami.Icon {
            anchors.fill: parent
            source: Plasmoid.icon
            active: button.containsMouse
        }
        // where the middle of this screen is, for the Grid popup's marker
        readonly property real screenMidX: Screen.virtualX + Screen.width / 2
        readonly property real screenMidY: Screen.virtualY + Screen.height / 2
        Item { id: marker; width: 1; height: 1 }
        Component.onCompleted: { start.centerMarker = marker; start.barButton = button; }
    }
    property Item centerMarker: null
    property Item barButton: null
    // put the marker in the middle of the bar: across the bar it spans the button, along it
    // it sits at the middle of the screen (it can lie outside the button: only its place counts)
    function placeCenterMarker() {
        if (!centerMarker || !barButton) return;
        const g = barButton.mapToGlobal(0, 0);
        if (vertical) {
            centerMarker.x = 0; centerMarker.width = barButton.width; centerMarker.height = 1;
            centerMarker.y = Math.round(barButton.screenMidY - g.y);
        } else {
            centerMarker.y = 0; centerMarker.height = barButton.height; centerMarker.width = 1;
            centerMarker.x = Math.round(barButton.screenMidX - g.x);
        }
    }

    // the HUD: a window over the whole screen, like Plasma's own dashboard; Grid: a popup
    // centred on the bar (CenterPopup)
    property var hudWindow: null
    property var gridWindow: null
    Component { id: hudComponent; HudWindow { k: start } }
    Component { id: gridComponent; CenterPopup { k: start } }
    function toggleWindow(visualParent) {
        let w;
        if (isHud) {
            if (!hudWindow) hudWindow = hudComponent.createObject(start, { visualParent: visualParent });
            w = hudWindow;
        } else {
            // Grid: a normal popup that thinks it belongs to a marker in the middle of the bar
            if (!gridWindow) gridWindow = gridComponent.createObject(start, { visualParent: start.centerMarker });
            start.placeCenterMarker();
            w = gridWindow;
        }
        query = "";
        w.toggle();
    }
    Connections {
        target: Plasmoid
        enabled: start.windowed
        function onActivated() { start.toggleWindow(start.compactRepresentationItem) }
    }

    fullRepresentation: Item {
        Layout.preferredWidth: menu.item ? menu.item.implicitWidth : 560
        Layout.preferredHeight: menu.item ? menu.item.implicitHeight : 600
        Layout.minimumWidth: Layout.preferredWidth
        Layout.minimumHeight: Layout.preferredHeight
        Layout.maximumWidth: Layout.preferredWidth
        Layout.maximumHeight: Layout.preferredHeight
        Loader {
            id: menu
            anchors.fill: parent
            active: !start.windowed
            sourceComponent: start.style === "rail" ? railMenu : terminalMenu
        }
        Component { id: terminalMenu; TerminalMenu { k: start } }
        Component { id: railMenu; RailMenu { k: start } }
    }
    onExpandedChanged: if (!expanded) query = ""

    Component.onCompleted: {
        if (Plasmoid.hasOwnProperty("activationTogglesExpanded")) Plasmoid.activationTogglesExpanded = Qt.binding(() => !start.windowed);
    }
}
