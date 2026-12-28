// Search: one search across nullos and Flathub (nullos first), or a category.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

ColumnLayout {
    id: pg
    spacing: 14
    property string where: "all"
    readonly property string q: root.query.trim().toLowerCase()
    readonly property string catName: {
        for (var i = 0; i < root.categories.length; i++) if (root.categories[i].key === root.category) return root.categories[i].name
        return ""
    }
    function rank(a) { return a.source === "null" ? 0 : a.source === "flathub" ? 1 : 2 }
    function score(a) {
        if (!pg.q) return 0
        var n = a.name.toLowerCase()
        return n === pg.q ? 0 : n.indexOf(pg.q) === 0 ? 1 : n.indexOf(pg.q) >= 0 ? 2 : 3
    }
    readonly property var found: {
        var list = root.apps.filter(function (a) {
            if (root.category && (a.categories || []).indexOf(root.category) < 0) return false
            if (!pg.q) return true
            return (a.name + " " + a.summary + " " + a.id).toLowerCase().indexOf(pg.q) >= 0
        })
        list.sort(function (x, y) {
            return pg.rank(x) - pg.rank(y) || pg.score(x) - pg.score(y) || x.name.localeCompare(y.name)
        })
        return list
    }
    readonly property int nOurs: found.filter(function (a) { return a.source === "null" }).length
    readonly property int nCommunity: found.filter(function (a) { return a.source === "community" }).length
    readonly property var shown: found.filter(function (a) { return where === "all" || where === a.source }).slice(0, 300)

    Item { implicitHeight: 14 }
    Kirigami.Heading { text: root.category ? pg.catName : "Search"; level: 1; Layout.leftMargin: 36 }
    Kirigami.SearchField {
        Layout.fillWidth: true; Layout.leftMargin: 36; Layout.rightMargin: 36
        visible: !root.category
        text: root.query
        placeholderText: "Search nullos, Flathub and community apps"
        delaySearch: true
        onTextChanged: root.query = text
        Component.onCompleted: forceActiveFocus()
    }
    component Chip: QQC2.Button {
        property string k
        checkable: true; checked: pg.where === k; highlighted: checked
        onClicked: pg.where = k
    }
    RowLayout {
        Layout.leftMargin: 36; spacing: 8
        Chip { k: "all"; text: "All · " + pg.found.length }
        Chip { k: "null"; text: "nullos · " + pg.nOurs }
        Chip { k: "flathub"; text: "Flathub · " + (pg.found.length - pg.nOurs - pg.nCommunity) }
        Chip { k: "community"; text: "Community · " + pg.nCommunity }
    }
    Rectangle {
        Layout.fillWidth: true; Layout.fillHeight: true; Layout.leftMargin: 36; Layout.rightMargin: 36; Layout.bottomMargin: 24
        radius: 12; color: Kirigami.Theme.backgroundColor; clip: true
        border.width: 1; border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.1)
        ListView {
            id: list
            anchors.fill: parent; anchors.margins: 1
            model: pg.shown
            header: QQC2.Label {
                width: list.width; padding: 12; leftPadding: 16; opacity: 0.7; font.pixelSize: 13
                text: !root.loaded ? "Loading apps…"
                    : pg.shown.length === 0 ? (pg.q ? "No apps for “" + root.query + "”" : "No apps here yet")
                    : pg.found.length > 300 ? "Showing the first 300 of " + pg.found.length + ": type more to narrow it down"
                    : pg.found.length + " app" + (pg.found.length === 1 ? "" : "s") + (pg.q ? " for “" + root.query + "”" : "") + ", nullos first, then Flathub, then community AppImages"
            }
            delegate: AppRow { app: modelData }
            QQC2.ScrollBar.vertical: QQC2.ScrollBar {}
        }
    }
}
