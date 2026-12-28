// Discover: the featured banner (glowing), apps picked for nullos as big tiles, categories.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Effects
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

QQC2.ScrollView {
    id: sv
    contentWidth: availableWidth
    readonly property var hero: root.featured.length ? root.featured[0] : null
    readonly property var picks: root.featured.slice(1)
    ColumnLayout {
        width: sv.availableWidth
        spacing: 26
        Item { implicitHeight: 2 }
        ColumnLayout {
            Layout.leftMargin: 36; Layout.rightMargin: 36; spacing: 4
            Kirigami.Heading { text: "Discover"; level: 1 }
            QQC2.Label { text: "Apps from nullos, Flathub and the community, each running in its own sandbox"; opacity: 0.7 }
        }
        // featured banner
        Item {
            visible: !!sv.hero
            Layout.fillWidth: true; Layout.leftMargin: 36; Layout.rightMargin: 36
            implicitHeight: banner.implicitHeight
            MultiEffect {
                anchors.fill: banner; source: banner
                shadowEnabled: true; shadowColor: Kirigami.Theme.highlightColor; shadowOpacity: 0.35; shadowBlur: 1.0
                shadowHorizontalOffset: 0; shadowVerticalOffset: 0; blurMax: 40
            }
            Rectangle {
                id: banner
                width: parent.width
                implicitHeight: bannerRow.implicitHeight + 64
                radius: 16
                color: Kirigami.Theme.backgroundColor
                border.width: 1; border.color: Kirigami.Theme.highlightColor
                RowLayout {
                    id: bannerRow
                    anchors.fill: parent; anchors.margins: 32
                    spacing: 24
                    AppIcon { size: 104; source: sv.hero ? sv.hero.icon : ""; name: sv.hero ? sv.hero.name : "" }
                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 6
                        QQC2.Label { text: "FEATURED · " + (sv.hero && sv.hero.source === "null" ? "NULLOS" : sv.hero && sv.hero.source === "community" ? "COMMUNITY" : "FLATHUB"); color: "#ff2e88"; font.pixelSize: 12; font.letterSpacing: 1 }
                        QQC2.Label { text: sv.hero ? sv.hero.name : ""; font.pixelSize: 30; font.weight: Font.DemiBold }
                        QQC2.Label { text: sv.hero ? sv.hero.summary : ""; opacity: 0.75; wrapMode: Text.Wrap; Layout.fillWidth: true }
                    }
                    QQC2.Button { text: "View"; highlighted: true; onClicked: root.showApp(sv.hero.key) }
                }
            }
        }
        // Null Labs' own apps
        ColumnLayout {
            visible: root.ours.length > 0
            Layout.fillWidth: true; Layout.leftMargin: 36; Layout.rightMargin: 36
            spacing: 12
            RowLayout {
                spacing: 10
                QQC2.Label { text: "MADE BY NULL LABS"; font.family: "Silkscreen"; font.pixelSize: 15; font.letterSpacing: 0.6; color: Kirigami.Theme.highlightColor }
                QQC2.Label { text: "our own apps, from their GitHub releases"; opacity: 0.6 }
            }
            GridLayout {
                Layout.fillWidth: true
                columns: Math.max(2, Math.floor((sv.availableWidth - 72 + 12) / (170 + 12)))
                columnSpacing: 12; rowSpacing: 12
                Repeater {
                    model: root.ours
                    AppTile { app: modelData; Layout.fillWidth: true; Layout.maximumWidth: 260 }
                }
            }
        }
        // picked for nullos
        ColumnLayout {
            visible: sv.picks.length > 0
            Layout.fillWidth: true; Layout.leftMargin: 36; Layout.rightMargin: 36
            spacing: 12
            RowLayout {
                Kirigami.Heading { text: "Picked for nullos"; level: 3; Layout.fillWidth: true }
                QQC2.Button { text: "See all"; flat: true; onClicked: root.search("") }
            }
            GridLayout {
                id: grid
                Layout.fillWidth: true
                columns: Math.max(2, Math.floor((sv.availableWidth - 72 + 12) / (170 + 12)))
                columnSpacing: 12; rowSpacing: 12
                Repeater {
                    model: sv.picks
                    AppTile { app: modelData; Layout.fillWidth: true; Layout.maximumWidth: 260 }
                }
            }
        }
        QQC2.Label {
            visible: root.loaded && !sv.hero && !sv.picks.length
            Layout.leftMargin: 36
            text: root.hasListing ? "Nothing picked yet: search for an app" : "Download the Flathub listing (above) to see apps"
            opacity: 0.7
        }
        // categories
        ColumnLayout {
            Layout.fillWidth: true; Layout.leftMargin: 36; Layout.rightMargin: 36; Layout.bottomMargin: 36
            spacing: 12
            Kirigami.Heading { text: "Categories"; level: 3 }
            GridLayout {
                Layout.fillWidth: true
                columns: Math.max(2, Math.floor((sv.availableWidth - 72 + 10) / (160 + 10)))
                columnSpacing: 10; rowSpacing: 10
                Repeater {
                    model: root.categories
                    QQC2.Button {
                        Layout.fillWidth: true; implicitHeight: 64
                        text: modelData.name.replace("&", "&&")      // a lone & marks a shortcut key
                        onClicked: root.showCategory(modelData.key)
                    }
                }
            }
        }
    }
}
