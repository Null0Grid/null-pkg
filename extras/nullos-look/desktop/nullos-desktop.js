// The nullos desktop layout (desktop handoff): system shortcuts in a column on the left
// (the desktop's own icons), app shortcuts in a column on the right (a frameless folder
// widget showing APPS). APPS is put in front of this script by null-desktop.
desktops().forEach(function (d) {
  d.currentConfigGroup = ["General"];
  d.writeConfig("arrangement", 1);      // columns, top to bottom
  d.writeConfig("alignment", 0);        // left
  d.writeConfig("iconSize", 3);         // 64 px, the design's 60 px tiles
  d.writeConfig("labelWidth", 1);
  d.writeConfig("textLines", 1);

  // replace an earlier apps column
  d.widgets("org.kde.plasma.folder").forEach(function (w) {
    w.currentConfigGroup = ["General"];
    if (String(w.readConfig("url", "")).indexOf("nullos/desktop-apps") >= 0) w.remove();
  });

  var g = screenGeometry(d.screen);
  var width = 130, height = Math.max(400, g.height - 150);   // stays clear of the bar
  var w = d.addWidget("org.kde.plasma.folder", g.width - width - 12, 12, width, height);
  w.userBackgroundHints = "NoBackground";
  w.currentConfigGroup = ["General"];
  w.writeConfig("url", APPS);
  w.writeConfig("arrangement", 1);
  w.writeConfig("alignment", 1);        // right
  w.writeConfig("iconSize", 3);
  w.writeConfig("labelMode", 0);        // no header
  w.writeConfig("viewMode", 0);         // icons
  w.writeConfig("textLines", 1);
  w.locked = true;
  print("desktop " + d.screen + ": apps column at x=" + (g.width - width - 12));
});
