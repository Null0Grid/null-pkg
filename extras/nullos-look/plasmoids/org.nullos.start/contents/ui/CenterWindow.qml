// Grid opens in the middle of the screen, just above the bar, like Windows: a clear window
// over the whole screen (Plasma's dashboard window) with the menu centred in it. A click
// outside the menu, or Esc, closes it.
import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.private.kicker as Kicker

Kicker.DashboardWindow {
    id: win
    required property var k

    backgroundColor: "transparent"
    keyEventProxy: menu.searchField

    onVisibleChanged: if (visible) { menu.reset(); menu.searchField.forceActiveFocus(); }
    onActiveChanged: if (!active && visible) visible = false
    onKeyEscapePressed: {
        if (menu.searchField.text) menu.searchField.text = "";
        else if (menu.allApps || menu.powerOpen) menu.reset();
        else visible = false;
    }

    mainItem: MouseArea {
        anchors.fill: parent
        onClicked: win.visible = false
        // where the bar is: above it at the bottom, beside it on a side wall
        readonly property int edge: Plasmoid.location
        Rectangle {     // shadow
            x: menu.x - 6; y: menu.y + 10; width: menu.width + 12; height: menu.height + 6
            radius: menu.radius + 6
            color: Qt.rgba(0, 0, 0, 0.45)
        }
        GridMenu {
            id: menu
            k: win.k
            x: parent.edge === PlasmaCore.Types.LeftEdge ? 96
             : parent.edge === PlasmaCore.Types.RightEdge ? parent.width - width - 96
             : Math.round((parent.width - width) / 2)
            y: parent.edge === PlasmaCore.Types.BottomEdge ? parent.height - height - 88
             : parent.edge === PlasmaCore.Types.TopEdge ? 88
             : Math.round((parent.height - height) / 2)
            width: implicitWidth
            height: implicitHeight
            // no Plasma popup frame here: our own thin edge and shadow, as in the mockup
            border.width: 1
            border.color: Qt.rgba(win.k.accent.r, win.k.accent.g, win.k.accent.b, 0.35)
            MouseArea { anchors.fill: parent; z: -1 }   // a click on the menu's background doesn't close it
        }
    }
}
