// The nullos floating bar, laid out like the desktop mockup:
// Null start, Task View | Terminal, Null File, All apps, Screenshot | cpu/ram/temps 2x2 |
// network, vol/bri/bat stacked, tray | clock.  EDGE (bottom, left or right), STYLE (float or
// full), HIDING and START (kickoff, terminal, grid, rail or hud) are put in front of this
// script by null-bar.
panels().forEach(function (p) { p.remove(); });

var bar = new Panel;
bar.location = EDGE;                       // bottom, or up the left or right wall
bar.height = (EDGE == "bottom") ? 56 : 68;  // thickness; the side walls stack the readouts
bar.floating = (STYLE == "float");
bar.lengthMode = (STYLE == "full") ? "fill" : "fit";   // full: the whole wall, like Windows
bar.alignment = "center";
bar.hiding = HIDING;   // dodgewindows: slides away when a window covers it (full screen, maximized)

function add(plugin, groups) {
  var w = bar.addWidget(plugin);
  for (var g in groups) {
    w.currentConfigGroup = [g];
    for (var k in groups[g]) w.writeConfig(k, groups[g][k]);
  }
  return w;
}
function sep() { add("org.kde.plasma.marginsseparator", {}); }

// a full bar keeps its icons in the middle of the wall: a stretching spacer at each end
if (STYLE == "full") add("org.kde.plasma.panelspacer", {});
// the start menu: KDE's own (Kickoff), or Null Start in one of its looks (null-bar start)
if (typeof START == "undefined" || START == "kickoff") add("org.kde.plasma.kickoff", { General: { icon: "nullos-start" } });
else add("org.nullos.start", { General: { icon: "nullos-start", style: START } });
add("org.kde.plasma.icon", { General: { url: "file:///usr/share/applications/nullos-taskview.desktop" } });
sep();
add("org.kde.plasma.icontasks", { General: {
  launchers: ["applications:org.kde.konsole.desktop",
              "applications:null-file-phosphor.desktop",
              "applications:org.kde.spectacle.desktop"],
  showOnlyCurrentDesktop: false } });
sep();
add("org.nullos.stats", {});
sep();
add("org.kde.plasma.networkmanagement", {});
add("org.nullos.levels", {});

// The tray stays for notifications; null-bar hides the items the bar shows itself
// (in a second pass, once Plasma has created the tray's inner containment).
add("org.kde.plasma.systemtray", {});
sep();
add("org.kde.plasma.digitalclock", { Appearance: {
  showDate: true, dateDisplayFormat: "BelowTime", dateFormat: "custom", customDateFormat: "dd / MM",
  use24hFormat: 2, autoFontAndSize: false, fontFamily: "JetBrains Mono", fontWeight: 700 } });
if (STYLE == "full") add("org.kde.plasma.panelspacer", {});
