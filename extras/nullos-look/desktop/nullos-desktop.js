// The nullos desktop layout (desktop handoff): one icon widget per shortcut, system on the
// left, apps on the right, in the design's order. LEFT and RIGHT (lists of launcher file
// URLs) are put in front of this script by null-desktop.
var TILE_W = 96, TILE_H = 104, PAD = 16;
desktops().forEach(function (d) {
  // replace what an earlier run made: icon widgets for our launchers, the old apps column
  d.widgets().forEach(function (w) {
    w.currentConfigGroup = ["General"];
    var url = String(w.readConfig("url", ""));
    if (url.indexOf("nullos/desktop-launchers") >= 0 || url.indexOf("nullos/desktop-apps") >= 0) w.remove();
  });
  var g = screenGeometry(d.screen);
  function column(list, x) {
    list.forEach(function (u, i) {
      var w = d.addWidget("org.kde.plasma.icon", x, PAD + i * TILE_H, TILE_W, TILE_H);
      w.userBackgroundHints = "NoBackground";
      w.currentConfigGroup = ["General"];
      w.writeConfig("url", u);
      w.locked = true;
    });
  }
  column(LEFT, PAD);
  column(RIGHT, g.width - TILE_W - PAD);
  print("desktop " + d.screen + ": " + LEFT.length + " left, " + RIGHT.length + " right (screen " + g.width + "x" + g.height + ")");
});
