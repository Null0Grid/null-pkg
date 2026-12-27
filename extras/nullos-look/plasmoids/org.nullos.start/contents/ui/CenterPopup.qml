// Grid opens in the middle, just above the bar, like Windows 11. It is an ordinary Plasma
// popup (the same kind as every other menu on the bar: Plasma's frame, the bar stays visible,
// no dark layer), told it belongs to an invisible 1-pixel marker that main.qml moves to the
// middle of the bar, so Plasma places it there instead of beside the Null button.
import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

PlasmaCore.Dialog {
    id: pop
    required property var k

    type: PlasmaCore.Dialog.AppletPopup
    location: Plasmoid.location            // above a bottom bar, beside a side one
    hideOnWindowDeactivate: true
    flags: Qt.WindowStaysOnTopHint

    // clicking the Null button while it's open: the click closes it by taking the focus away,
    // so don't open it again straight after
    property double hiddenAt: 0
    function toggle() {
        if (visible) { visible = false; return; }
        if (Date.now() - hiddenAt < 300) return;
        menu.reset();
        visible = true;
        requestActivate();
        menu.searchField.forceActiveFocus();
    }
    onVisibleChanged: if (!visible) { k.query = ""; hiddenAt = Date.now(); }

    mainItem: GridMenu {
        id: menu
        k: pop.k
        width: implicitWidth
        height: implicitHeight
        color: "transparent"                // Plasma's popup frame is the background
        Keys.onEscapePressed: pop.visible = false
    }
}
