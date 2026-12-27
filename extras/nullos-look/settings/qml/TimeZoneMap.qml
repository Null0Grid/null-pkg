// The offline time zone map: the world as dots, every time zone's main city as a point
// (from /usr/share/zoneinfo/zone1970.tab, part of the system's time zone data), and a
// click picks the nearest one. Like Ubuntu's installer map, without needing the internet.
import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import "WorldDots.js" as World

Item {
    id: map
    property string selected: ""          // the zone shown with a ring
    property string hovered: ""
    signal picked(string zone)

    readonly property var zones: load()
    implicitHeight: width * World.rows.length / World.rows[0].length
    clip: true

    // zone1970.tab coordinates are ISO 6709: +DDMM+DDDMM or +DDMMSS+DDDMMSS
    function deg(s, degDigits) {
        var sign = s[0] === "-" ? -1 : 1, d = s.slice(1)
        var v = parseInt(d.slice(0, degDigits)) + parseInt(d.slice(degDigits, degDigits + 2)) / 60
        if (d.length > degDigits + 2) v += parseInt(d.slice(degDigits + 2, degDigits + 4)) / 3600
        return sign * v
    }
    function load() {
        var out = []
        nullos.readFile("/usr/share/zoneinfo/zone1970.tab").split("\n").forEach(function (l) {
            if (!l || l[0] === "#") return
            var f = l.split("\t")
            var m = f[1] && f[1].match(/^([+-]\d+)([+-]\d+)$/)
            if (!m) return
            var lat = deg(m[1], 2)
            if (lat < World.bottom) return       // Antarctic stations sit below the map; the list has them
            out.push({ zone: f[2], lat: lat, lon: deg(m[2], 3) })
        })
        return out
    }
    function px(lon) { return (lon + 180) / 360 * width }
    function py(lat) { return (World.top - lat) / (World.top - World.bottom) * height }
    function nearest(x, y) {
        var lon = x / width * 360 - 180, lat = World.top - y / height * (World.top - World.bottom)
        var best = "", bd = 1e9, k = Math.cos(lat * Math.PI / 180)
        zones.forEach(function (z) {
            var dl = Math.abs(z.lon - lon); if (dl > 180) dl = 360 - dl
            var dd = (dl * k) * (dl * k) + (z.lat - lat) * (z.lat - lat)
            if (dd < bd) { bd = dd; best = z.zone }
        })
        return best
    }
    function find(zone) { for (var i = 0; i < zones.length; i++) if (zones[i].zone === zone) return zones[i]; return null }

    Canvas {   // the land, in the mode's text colour so it fits Dark, Color and White
        id: land
        anchors.fill: parent
        onWidthChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d"), c = Kirigami.Theme.textColor
            ctx.reset()
            ctx.fillStyle = Qt.rgba(c.r, c.g, c.b, 0.22)
            var rows = World.rows, sx = width / rows[0].length, sy = height / rows.length, r = Math.min(sx, sy) * 0.3
            for (var y = 0; y < rows.length; y++)
                for (var x = 0; x < rows[y].length; x++)
                    if (rows[y][x] === "1") { ctx.beginPath(); ctx.arc((x + 0.5) * sx, (y + 0.5) * sy, r, 0, 2 * Math.PI); ctx.fill() }
        }
    }
    Repeater {   // every time zone's city, faint
        model: map.zones
        delegate: Rectangle {
            required property var modelData
            width: 3; height: 3; radius: 1.5
            x: map.px(modelData.lon) - 1.5; y: map.py(modelData.lat) - 1.5
            color: Kirigami.Theme.highlightColor
            opacity: 0.45
        }
    }
    Repeater {   // the hovered one and the chosen one
        model: [ { z: map.hovered, strong: false }, { z: map.selected, strong: true } ]
        delegate: Item {
            required property var modelData
            readonly property var at: modelData.z ? map.find(modelData.z) : null
            visible: at !== null
            x: at ? map.px(at.lon) : 0; y: at ? map.py(at.lat) : 0
            Rectangle {
                width: modelData.strong ? 14 : 10; height: width; radius: width / 2
                x: -width / 2; y: -height / 2
                color: "transparent"; border.width: 2
                border.color: Kirigami.Theme.highlightColor
                opacity: modelData.strong ? 1 : 0.6
                Rectangle { anchors.centerIn: parent; width: 4; height: 4; radius: 2; color: Kirigami.Theme.highlightColor }
            }
            QQC2.Label {   // name tag, kept inside the map
                visible: modelData.strong || map.hovered !== map.selected
                text: modelData.z.replace(/_/g, " ").split("/").slice(-1)[0]
                font.bold: modelData.strong
                x: Math.min(map.width - parent.x - width - 4, 10); y: -height / 2 - (modelData.strong ? 0 : 14)
                padding: 3
                background: Rectangle { color: Kirigami.Theme.backgroundColor; opacity: 0.85; radius: 3 }
            }
        }
    }
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPositionChanged: function (e) { map.hovered = map.nearest(e.x, e.y) }
        onExited: map.hovered = ""
        onClicked: function (e) { map.picked(map.nearest(e.x, e.y)) }
    }
}
