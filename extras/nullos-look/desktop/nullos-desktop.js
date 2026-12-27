// The nullos desktop, Windows-style: whatever is in your Desktop folder shows as an icon
// (Add to desktop in the start menu puts an app there). This removes the fixed shortcut
// widgets an earlier nullos placed, and lines the icons up from the top left, downwards.
desktops().forEach(function (d) {
  var removed = 0;
  d.widgets().forEach(function (w) {
    w.currentConfigGroup = ["General"];
    var url = String(w.readConfig("url", ""));
    if (url.indexOf("nullos/desktop-launchers") >= 0 || url.indexOf("nullos/desktop-apps") >= 0) { w.remove(); removed++; }
  });
  if (d.type == "org.kde.plasma.folder") {
    d.currentConfigGroup = ["General"];
    d.writeConfig("url", "desktop:/");
    d.writeConfig("arrangement", 1);   // columns: top to bottom, then the next column
    d.writeConfig("alignment", 0);     // from the left
    d.reloadConfig();
  }
  print("desktop " + d.screen + ": " + removed + " old shortcut(s) removed (" + d.type + ")");
});
