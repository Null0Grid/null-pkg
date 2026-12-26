// The nullos desktop layout (desktop handoff): one icon widget per shortcut, system on the
// left, apps on the right, in the design's order. LEFT and RIGHT (lists of launcher file
// URLs), SCREEN_W, SCREEN_H and BAR_EDGE are put in front of this script by null-desktop.
var TILE_W = 96, TILE_H = 104, PAD = 16;
var BAR = 84;   // a bar on the left or right wall: keep the shortcuts this far in from it
desktops().forEach(function (d) {
  // replace what an earlier run made: icon widgets for our launchers, the old apps column
  d.widgets().forEach(function (w) {
    w.currentConfigGroup = ["General"];
    var url = String(w.readConfig("url", ""));
    if (url.indexOf("nullos/desktop-launchers") >= 0 || url.indexOf("nullos/desktop-apps") >= 0) w.remove();
  });
  // the live size from kscreen-doctor (null-desktop passes it); screenGeometry() can still
  // report the size the session started with, e.g. after the VM window was resized
  var g = (SCREEN_W > 0) ? { width: SCREEN_W, height: SCREEN_H } : screenGeometry(d.screen);
  function column(list, x) {
    list.forEach(function (u, i) {
      var w = d.addWidget("org.kde.plasma.icon", x, PAD + i * TILE_H, TILE_W, TILE_H);
      w.userBackgroundHints = "NoBackground";
      w.currentConfigGroup = ["General"];
      w.writeConfig("url", u);
      w.locked = true;
    });
  }
  column(LEFT, PAD + (BAR_EDGE == "left" ? BAR : 0));
  column(RIGHT, g.width - TILE_W - PAD - (BAR_EDGE == "right" ? BAR : 0));
  print("desktop " + d.screen + ": " + LEFT.length + " left, " + RIGHT.length + " right (screen " + g.width + "x" + g.height + ")");
});
