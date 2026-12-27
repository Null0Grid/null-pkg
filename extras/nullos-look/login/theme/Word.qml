// A word you can press: keyboard, mouse and screen reader. Quiet until hovered or focused.
import QtQuick

Text {
    id: word
    property var look
    property bool lit: hover.hovered || activeFocus
    signal pressed()
    color: lit ? look.accent : look.quiet
    font.family: "Null Mono"
    font.pixelSize: 24
    font.underline: activeFocus
    textFormat: Text.PlainText
    activeFocusOnTab: visible
    Accessible.role: Accessible.Button
    Accessible.name: text
    Accessible.onPressAction: pressed()
    Keys.onReturnPressed: pressed()
    Keys.onEnterPressed: pressed()
    Keys.onSpacePressed: pressed()
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: word.pressed() }
}
