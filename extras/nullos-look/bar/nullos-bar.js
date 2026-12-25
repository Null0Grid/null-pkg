// The nullos floating bar, laid out like the desktop mockup:
// Null start, Task View | Terminal, Null File, All apps, Screenshot | cpu/ram/temps 2x2 |
// network, vol/bri/bat stacked, tray | clock.  ALIGN is put in front of this script by null-bar.
panels().forEach(function (p) { p.remove(); });

var bar = new Panel;
bar.location = "bottom";
bar.height = 56;
bar.floating = true;
bar.lengthMode = "fit";
bar.alignment = ALIGN;
bar.hiding = "none";

function add(plugin, groups) {
  var w = bar.addWidget(plugin);
  for (var g in groups) {
    w.currentConfigGroup = [g];
    for (var k in groups[g]) w.writeConfig(k, groups[g][k]);
  }
  return w;
}
function sep() { add("org.kde.plasma.marginsseparator", {}); }

add("org.kde.plasma.kickoff", { General: { icon: "nullos-start" } });
add("org.kde.plasma.icon", { General: { url: "file:///usr/share/applications/nullos-taskview.desktop" } });
sep();
add("org.kde.plasma.icontasks", { General: {
  launchers: ["applications:org.kde.konsole.desktop",
              "applications:null-file-phosphor.desktop",
              "applications:nullos-allapps.desktop",
              "applications:org.kde.spectacle.desktop"],
  showOnlyCurrentDesktop: false } });
sep();
add("org.nullos.stats", {});
sep();
add("org.kde.plasma.networkmanagement", {});
add("org.nullos.levels", {});

// The tray stays for notifications and other status icons, but the items the bar now
// shows itself move into its overflow popup.
var tray = add("org.kde.plasma.systemtray", {});
var trayBox = desktopById(tray.readConfig("SystrayContainmentId"));
if (trayBox) {
  trayBox.currentConfigGroup = ["General"];
  trayBox.writeConfig("hiddenItems", ["org.kde.plasma.networkmanagement", "org.kde.plasma.volume",
    "org.kde.plasma.battery", "org.kde.plasma.brightness", "org.kde.plasma.clipboard",
    "org.kde.plasma.manage-inputmethod", "org.kde.kscreen"]);
}
sep();
add("org.kde.plasma.digitalclock", { Appearance: {
  showDate: true, dateDisplayFormat: "BelowTime", dateFormat: "custom", customDateFormat: "dd / MM",
  use24hFormat: 2, autoFontAndSize: false, fontFamily: "JetBrains Mono", fontWeight: 700 } });
