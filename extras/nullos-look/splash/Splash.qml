/*
    nullos sign-in screen (KSplash), shown between the login screen and the desktop.
    SPDX-License-Identifier: GPL-3.0-only

    This loads the animation you picked in Settings > Login & Loading, from animations/.
    The choice is in ~/.config/nullos-splash.conf ([Splash] animation=horizon|terminal|
    pulse|scan|minimal); Horizon if there's none.

    One file for all three modes: colors come from Look.js next to it, pictures from images/.
    make-splash.py copies splash/ into each mode's Global Theme; edit it in splash/, not there.
*/
import QtQuick
import QtCore
import "Look.js" as Look

Rectangle {
    id: root
    color: Look.backdrop

    // set by ksplashqml (see animations/Progress.qml)
    property int stage: 0

    readonly property var files: ({ horizon: "Horizon.qml", terminal: "Terminal.qml", pulse: "Pulse.qml",
                                    scan: "Scan.qml", minimal: "Minimal.qml" })
    Settings {
        id: choice
        location: StandardPaths.writableLocation(StandardPaths.GenericConfigLocation) + "/nullos-splash.conf"
        category: "Splash"
        property string animation: "horizon"
    }
    Loader {
        id: anim
        anchors.fill: parent
        source: "animations/" + (root.files[choice.animation] || "Horizon.qml")
        // a broken or missing file falls back to Horizon
        onStatusChanged: if (status === Loader.Error && source.toString().indexOf("Horizon") < 0) source = "animations/Horizon.qml"
    }
    Binding { target: anim.item; property: "stage"; value: root.stage; when: anim.status === Loader.Ready }
}
